import DeckCore
import Foundation

extension TodayStore {
    public func toggleComplete(_ id: TodoID) {
        guard let item = currentList?.item(id) else { return }
        if item.isLingering, graceTasks[id] != nil {
            cancelGrace(id)
            actions.say("Reopened")
        } else {
            perform(item.isDone ? .reopen : .complete, on: id)
        }
    }

    public func toggleEvening(_ id: TodoID) {
        guard let item = currentList?.item(id) else { return }
        guard !item.isDone else {
            actions.say("That to-do is already done")
            return
        }
        perform(item.todo.isEvening ? .today : .evening, on: id)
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
        opener.open(url)
    }

    func perform(_ change: TodoChange, on id: TodoID, isUndo: Bool = false) {
        guard let original = currentList?.item(id)?.todo else { return }
        guard !isAwaitingCreation(id) else {
            actions.say("Still adding it")
            return
        }
        overrides[id] = TodoOverride(todo: change.applied(to: original), sentAt: nil)
        if change == .complete, !isUndo {
            lingering.insert(id)
            graceTasks[id] = Task { [weak self] in
                guard let self else { return }
                try? await Task.sleep(for: self.timing.grace)
                guard !Task.isCancelled else { return }
                self.graceTasks[id] = nil
                self.keepPosition(of: id) { self.lingering.remove(id) }
                self.send(change, to: id, original: original)
            }
        } else {
            send(change, to: id, original: original)
        }
        if isUndo {
            actions.say("Undone")
        } else if !change.isUndoable {
            actions.say(change.doneText)
        } else {
            actions.done(change.doneText) { [weak self] in self?.undo(change, on: id, original: original) }
        }
    }

    private func undo(_ change: TodoChange, on id: TodoID, original: Todo) {
        if graceTasks[id] != nil {
            cancelGrace(id)
            actions.say("Undone")
        } else {
            perform(change.inverse(of: original), on: id, isUndo: true)
        }
    }

    func isAwaitingCreation(_ id: TodoID) -> Bool {
        created.contains { $0.todo.id == id && $0.realID == nil }
    }

    private func cancelGrace(_ id: TodoID) {
        graceTasks.removeValue(forKey: id)?.cancel()
        lingering.remove(id)
        overrides[id] = nil
    }

    private func send(_ change: TodoChange, to id: TodoID, original: Todo) {
        let provider = provider
        let mutation = change.mutation
        Task { [weak self] in
            guard let self else { return }
            do {
                _ = try await Deadline.run(within: self.writeTimeout) { try await provider.apply(mutation, to: id) }
                if case .notes = change { self.unsavedNotes[id] = nil }
                self.overrides[id]?.sentAt = self.now()
                await self.refresh()
            } catch {
                StateLog.state.error("A to-do change failed: \(String(describing: error), privacy: .public)")
                self.keepPosition(of: id) { self.overrides[id] = nil }
                if case let .notes(notes) = change { self.unsavedNotes[id] = notes }
                self.actions.failed(change.failureText) { [weak self] in self?.perform(change, on: id) }
            }
        }
    }
}
