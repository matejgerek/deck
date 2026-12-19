import DeckCore
import Foundation

extension TodayStore {
    @discardableResult
    public func complete(_ id: TodoID) -> IntentOutcome {
        guard let item = currentList?.item(id) else { return Self.notInToday }
        guard !item.isDone else { return .refused("It's already done: \(item.todo.title)") }
        return perform(.complete, on: id)
    }

    @discardableResult
    public func reopen(_ id: TodoID) -> IntentOutcome {
        guard let item = currentList?.item(id) else { return Self.notInToday }
        if item.isLingering, graceTasks[id] != nil {
            cancelGrace(id)
            actions.say("Reopened")
            return .ok("Reopened: \(item.todo.title)")
        }
        guard item.isDone else { return .refused("It's still open: \(item.todo.title)") }
        return perform(.reopen, on: id)
    }

    @discardableResult
    public func cancel(_ id: TodoID) -> IntentOutcome {
        guard let item = currentList?.item(id) else { return Self.notInToday }
        guard !item.isDone else { return .refused("It's already done; reopen it first: \(item.todo.title)") }
        return perform(.cancel, on: id)
    }

    @discardableResult
    public func schedule(_ id: TodoID, to when: TodoSchedule) -> IntentOutcome {
        schedule(id, to: when, label: when.label(), option: nil)
    }

    @discardableResult
    public func edit(_ id: TodoID, _ edit: TodoEdit) -> IntentOutcome {
        self.edit(id, edit, properties: [:])
    }

    @discardableResult
    public func move(_ id: TodoID, to place: TodoPlace, title: String?) -> IntentOutcome {
        guard let item = currentList?.item(id) else { return Self.notInToday }
        guard item.todo.place != place else {
            return .refused("It's already there: \(item.todo.title)")
        }
        return perform(.move(place, title: title), on: id)
    }

    func schedule(_ id: TodoID, to when: TodoSchedule, label: String, option: String?) -> IntentOutcome {
        guard let item = currentList?.item(id) else { return Self.notInToday }
        guard !item.isDone else {
            actions.say("That to-do is already done")
            return .refused("It's already done; reopen it first: \(item.todo.title)")
        }
        guard !isAwaitingCreation(id) else {
            actions.say("Still adding it")
            return Self.stillAdding
        }
        var context = TodoIntentContext()
        if let option, when != .today, when != .anytime {
            context.event = "todo.deferred"
            context.properties["option"] = .string(option)
        }
        switch when {
        case .evening:
            guard !item.todo.isEvening else {
                actions.say("Already in This Evening")
                return .refused("It's already in This Evening: \(item.todo.title)")
            }
            if !item.todo.isInToday, let full = nowIsFull() { return full }
            return perform(.evening, on: id, context: context)
        case .today:
            if item.todo.isEvening { return perform(.today, on: id, context: context) }
            guard !item.todo.isInToday else { return .refused("It's already in Now: \(item.todo.title)") }
            if let full = nowIsFull() { return full }
            return perform(.intoNow, on: id, context: context)
        case .anytime:
            guard item.todo.isInToday else { return .refused("It isn't in Now: \(item.todo.title)") }
            return perform(.outOfNow, on: id, context: context)
        case .tomorrow, .date, .someday:
            var properties = positionProperties(item)
            properties["option"] = .string(option ?? when.activityOption)
            return deferTodo(item, to: when, label: label, properties: properties)
        }
    }

    public func toggleNow(_ id: TodoID) {
        guard let item = currentList?.item(id) else { return }
        schedule(id, to: item.todo.isInToday ? .anytime : .today)
    }

    public func moveToSomeday(_ id: TodoID) {
        _ = schedule(id, to: .someday, label: TodoSchedule.someday.label(), option: "someday")
    }

    func nowIsFull() -> IntentOutcome? {
        guard let list = currentList, list.nowCount >= Self.nowLimit else { return nil }
        actions.say("Now holds \(Self.nowLimit). Take one out with T first")
        let titles = list.now.filter { !$0.isDone }.map(\.todo.title).joined(separator: "; ")
        return .refused("Now is full (\(Self.nowLimit) to-dos): \(titles). Ask which one to take out first")
    }

    func edit(_ id: TodoID, _ edit: TodoEdit, properties: [String: ActivityValue]) -> IntentOutcome {
        guard let item = currentList?.item(id) else { return Self.notInToday }
        guard !edit.isEmpty else { return .refused("Nothing to change") }
        if let title = edit.title, title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return .refused("A to-do needs a title")
        }
        let notes = edit.applied(to: item.todo).notes
        guard notes.count <= Self.notesLimit else { return .refused("Notes can be up to 10,000 characters") }
        return perform(.edit(edit), on: id, context: TodoIntentContext(properties: properties))
    }

    private func deferTodo(_ item: TodayItem, to when: TodoSchedule, label: String, properties: [String: ActivityValue]) -> IntentOutcome {
        let id = item.id
        let original = item.todo
        let corr = activity.correlation()
        keepPosition(of: id) { hidden.insert(id) }
        activity.log("todo.deferred", target: .todo(id), outcome: .pending, corr: corr, label: original.title, p: properties)
        actions.done("Moved to \(label)", event: "todo.deferred", corr: corr) { [weak self] in
            self?.undoDefer(id, original: original)
        }
        sendSchedule(when, to: id, corr: corr) { [weak self] in
            guard let self else { return }
            if !self.writeQueue.isBusy(id) { self.hidden.remove(id) }
            self.actions.failed("Couldn't move it", event: "todo.deferred") { [weak self] in
                guard let self, let item = self.currentList?.item(id) else { return }
                _ = self.deferTodo(item, to: when, label: label, properties: properties)
            }
        }
        return .ok("Moved to \(label): \(original.title)")
    }

    private func undoDefer(_ id: TodoID, original: Todo) {
        hidden.remove(id)
        actions.say("Undone")
        let back: TodoSchedule = original.isEvening ? .evening : original.isInToday ? .today : .anytime
        sendSchedule(back, to: id, corr: nil) { [weak self] in
            self?.actions.failed("Couldn't move it back") { [weak self] in self?.undoDefer(id, original: original) }
        }
    }
}
