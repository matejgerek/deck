import DeckCore
import Foundation

extension MeetingsStore {
    var focusedItem: FocusedItem? {
        switch cursorRow {
        case let .group(id)?, let .recent(id)?:
            return FocusedItem(.meeting(id), title: meeting(id)?.title)
        case let .suggestion(meetingID, suggestionID)?:
            guard let index = index(of: suggestionID, in: meetingID) else { return nil }
            let title = lookup(suggestionID, in: meetingID)?.suggestion.title
            return FocusedItem(.suggestion(index, of: meetingID), title: title)
        case nil:
            return nil
        }
    }

    func logDecision(
        _ decision: String,
        _ suggestion: SuggestedTodo,
        in meeting: Meeting,
        surface: String?,
        bulk: Bool,
        started: Date,
        ok: Bool
    ) {
        guard let index = index(of: suggestion.id, in: meeting.id) else { return }
        var properties: [String: ActivityValue] = [
            "decision": .string(decision),
            "index": .int(index),
            "bulk": .bool(bulk),
            "has_due": .bool(suggestion.due != nil),
            "for_me": .bool(suggestion.owner == .me),
        ]
        if let surface { properties["surface"] = .string(surface) }
        if let minutes = meeting.minutesSinceEnd(at: activity.now()) { properties["since_ready_min"] = .int(minutes) }
        activity.log(
            "suggestion.decided",
            target: .suggestion(index, of: meeting.id),
            outcome: ok ? .ok : .failed,
            ms: activity.milliseconds(since: started),
            label: suggestion.title,
            p: properties
        )
    }

    func logCreated(_ todo: TodoID, draft: TodoDraft) {
        activity.log(
            "todo.created",
            target: .todo(todo),
            outcome: .ok,
            label: draft.title,
            p: ["via": "meeting", "tag_count": 0, "has_estimate": false, "has_deadline": .bool(draft.deadline != nil)]
        )
    }

    func undoAdd(_ suggestion: SuggestionID, in meeting: MeetingID) {
        if let todo = addedTodos[suggestion] {
            revertAdd(suggestion, todo: todo, in: meeting)
        } else if inFlight[suggestion] == .adding {
            undoRequested.insert(suggestion)
        }
    }

    func revertAdd(_ suggestion: SuggestionID, todo: TodoID, in meeting: MeetingID) {
        guard let removeTodo else { return }
        let pipeline = pipeline
        Task { [weak self] in
            guard let self else { return }
            do {
                try await Deadline.run(within: self.writeTimeout) { try await removeTodo(todo) }
                try await Deadline.run(within: self.timeout) {
                    try await pipeline.setSuggestionState(.pending, of: suggestion, in: meeting)
                }
                self.unsettle(suggestion, was: .added)
            } catch {
                StateLog.state.error("Adding a suggested to-do wasn't undone: \(String(describing: error), privacy: .public)")
                self.fail("Couldn't undo adding a suggested to-do") { [weak self] in
                    self?.revertAdd(suggestion, todo: todo, in: meeting)
                }
            }
        }
    }

    func undoSkip(_ suggestion: SuggestionID, in meeting: MeetingID) {
        let pipeline = pipeline
        Task { [weak self] in
            guard let self else { return }
            do {
                try await Deadline.run(within: self.timeout) {
                    try await pipeline.setSuggestionState(.pending, of: suggestion, in: meeting)
                }
                self.unsettle(suggestion, was: .skipped)
            } catch {
                StateLog.state.error("Skipping a suggested to-do wasn't undone: \(String(describing: error), privacy: .public)")
                self.fail("Couldn't undo skipping a suggested to-do") { [weak self] in self?.undoSkip(suggestion, in: meeting) }
            }
        }
    }

    private func unsettle(_ suggestion: SuggestionID, was display: SuggestionDisplay) {
        resolved[suggestion] = nil
        lingering.remove(suggestion)
        addedTodos[suggestion] = nil
        if display == .added {
            addedCount = max(0, addedCount - 1)
        } else {
            skippedCount = max(0, skippedCount - 1)
        }
        reload(.change)
    }
}
