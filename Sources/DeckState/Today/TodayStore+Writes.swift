import DeckCore
import Foundation

extension TodayStore {
    public func toggleComplete(_ id: TodoID) {
        guard let item = currentList?.item(id) else { return }
        if item.isDone {
            reopen(id)
        } else {
            complete(id)
        }
    }

    public func toggleEvening(_ id: TodoID) {
        guard let item = currentList?.item(id) else { return }
        schedule(id, to: item.todo.isEvening ? .today : .evening)
    }

    public func openMeeting(_ reference: MeetingReference) {
        guard let meetingOpener else {
            actions.say("Meetings aren't available here")
            return
        }
        meetingOpener(reference.id)
    }

    public func openInThings(_ id: TodoID) {
        guard !isAwaitingCreation(id), var components = URLComponents(string: "things:///show") else { return }
        components.queryItems = [URLQueryItem(name: "id", value: id.rawValue)]
        guard let url = components.url else { return }
        activity.log(
            "todo.opened_in_things",
            target: .todo(id),
            label: currentList?.item(id)?.todo.title,
            p: ["from": detail?.todo == id ? "detail" : "list"]
        )
        opener.open(url)
    }

    @discardableResult
    func perform(
        _ change: TodoChange,
        on id: TodoID,
        isUndo: Bool = false,
        context: TodoIntentContext = TodoIntentContext()
    ) -> IntentOutcome {
        guard let item = currentList?.item(id) else { return Self.notInToday }
        let original = item.todo
        guard !isAwaitingCreation(id) else {
            actions.say("Still adding it")
            return Self.stillAdding
        }
        let properties = intentProperties(item, change: change).merging(context.properties) { $1 }
        let write = overrides[id, default: OptimisticOverride(original: original)].add(change)
        let event = context.event ?? change.event
        let text = context.doneText ?? change.doneText
        let corr = activity.correlation()
        if isUndo {
            send(change, to: id, write: write, corr: nil)
            actions.say("Undone")
            return .ok("Undone: \(original.title)")
        }
        if change == .complete {
            startGrace(id, original: original, write: write, corr: corr, properties: properties)
        } else {
            activity.log(event, target: .todo(id), outcome: .pending, corr: corr, label: original.title, p: properties)
            send(change, to: id, write: write, corr: corr)
        }
        var undo: (@MainActor () -> Void)?
        if change.isUndoable {
            undo = { [weak self] in self?.undo(change, on: id, original: original) }
        }
        actions.done(text, event: event, corr: corr, undo: undo)
        return .ok("\(text): \(original.title)")
    }

    func isAwaitingCreation(_ id: TodoID) -> Bool {
        created.contains { $0.todo.id == id && $0.realID == nil }
    }

    func cancelGrace(_ id: TodoID) {
        guard let task = graceTasks.removeValue(forKey: id) else { return }
        task.cancel()
        if let pending = graceIntents.removeValue(forKey: id) {
            var properties = pending.properties
            properties["undone_in_grace"] = true
            activity.log(
                "todo.completed",
                target: .todo(id),
                outcome: .cancelled,
                corr: pending.corr,
                label: currentList?.item(id)?.todo.title,
                p: properties
            )
            overrides[id] = overrides[id]?.without(pending.write)
        }
        lingering.remove(id)
    }

    func sendSchedule(_ schedule: TodoSchedule, to id: TodoID, corr: String?, onFailure: @escaping @MainActor () -> Void) {
        let provider = provider
        let started = activity.now()
        let work = writeQueue.add(for: id, within: writeTimeout) { try await provider.apply(.schedule(schedule), to: id) }
        Task { [weak self] in
            let result = await work.result
            guard let self else { return }
            do {
                let report = try result.get()
                self.logSettled(.schedule(schedule), on: id, corr: corr, started: started, result: .success(report))
                await self.refresh()
            } catch {
                StateLog.state.error("Moving a to-do failed: \(String(describing: error), privacy: .public)")
                self.logSettled(.schedule(schedule), on: id, corr: corr, started: started, result: .failure(error))
                onFailure()
            }
        }
    }

    private func startGrace(_ id: TodoID, original: Todo, write: UUID, corr: String, properties: [String: ActivityValue]) {
        lingering.insert(id)
        graceIntents[id] = TodoGraceIntent(write: write, corr: corr, origin: ActivityOrigin.current, properties: properties)
        graceTasks[id] = Task { [weak self] in
            guard let self else { return }
            try? await Task.sleep(for: self.timing.grace)
            guard !Task.isCancelled else { return }
            self.graceTasks[id] = nil
            self.graceIntents[id] = nil
            self.keepPosition(of: id) { self.lingering.remove(id) }
            var settled = properties
            settled["undone_in_grace"] = false
            self.activity.log("todo.completed", target: .todo(id), outcome: .pending, corr: corr, label: original.title, p: settled)
            self.send(.complete, to: id, write: write, corr: corr)
        }
    }

    private func undo(_ change: TodoChange, on id: TodoID, original: Todo) {
        if change == .complete, graceTasks[id] != nil {
            cancelGrace(id)
            actions.say("Undone")
        } else {
            perform(change.inverse(of: original), on: id, isUndo: true)
        }
    }

    private func send(_ change: TodoChange, to id: TodoID, write: UUID, corr: String?) {
        let provider = provider
        let mutation = change.mutation
        let started = activity.now()
        let work = writeQueue.add(for: id, within: writeTimeout) { try await provider.apply(mutation, to: id) }
        Task { [weak self] in
            let result = await work.result
            guard let self else { return }
            do {
                let report = try result.get()
                self.logSettled(mutation, on: id, corr: corr, started: started, result: .success(report))
                if case let .edit(edit) = change, edit.notes != nil { self.unsavedNotes[id] = nil }
                self.overrides[id]?.markSent(write, at: self.now())
                await self.refresh()
            } catch {
                StateLog.state.error("A to-do change failed: \(String(describing: error), privacy: .public)")
                self.logSettled(mutation, on: id, corr: corr, started: started, result: .failure(error))
                self.keepPosition(of: id) { self.overrides[id] = self.overrides[id]?.without(write) }
                if case let .edit(edit) = change, let notes = edit.notes { self.unsavedNotes[id] = notes }
                self.actions.failed(change.failureText, event: change.event) { [weak self] in self?.perform(change, on: id) }
            }
        }
    }

    static let notInToday = IntentOutcome.refused("That to-do isn't in Open work right now; pick one from Open work")
    static let stillAdding = IntentOutcome.refused("It's still being added; try again in a moment")
}
