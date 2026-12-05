import DeckCore
import Foundation

extension MeetingsStore {
    public var selectedSuggestion: (meeting: Meeting, suggestion: SuggestedTodo)? {
        guard case let .suggestion(meeting, suggestion)? = selectedRow else { return nil }
        return lookup(suggestion, in: meeting)
    }

    public var selectedGroup: SuggestionGroup? {
        switch selectedRow {
        case let .group(meeting)?, let .suggestion(meeting, _)?:
            groups.first { $0.id == meeting }
        case .recent?, nil:
            nil
        }
    }

    public func addSelected() {
        guard let selected = selectedSuggestion else { return }
        add(selected.suggestion, from: selected.meeting)
    }

    public func skipSelected() {
        guard let selected = selectedSuggestion else { return }
        skip(selected.suggestion, from: selected.meeting)
    }

    public func addAllSelected() {
        guard let group = selectedGroup else { return }
        addAll(from: group.meeting, suggestions: group.suggestions)
    }

    public func add(_ suggestion: SuggestedTodo, from meeting: Meeting) {
        guard display(suggestion) == .pending else { return }
        clearFailure()
        activity[suggestion.id] = .adding
        Task { [weak self] in
            guard let self else { return }
            let added = await self.send(add: suggestion, from: meeting)
            guard !added else { return }
            self.fail("Couldn't add “\(suggestion.title)” to Things") { [weak self] in
                self?.add(suggestion, from: meeting)
            }
        }
    }

    public func skip(_ suggestion: SuggestedTodo, from meeting: Meeting) {
        guard display(suggestion) == .pending else { return }
        clearFailure()
        activity[suggestion.id] = .skipping
        let pipeline = pipeline
        Task { [weak self] in
            guard let self else { return }
            do {
                try await Deadline.run(within: self.timeout) {
                    try await pipeline.setSuggestionState(.skipped, of: suggestion.id, in: meeting.id)
                }
                self.settle(suggestion.id, as: .skipped)
            } catch {
                StateLog.state.error("Suggested to-do wasn't skipped: \(String(describing: error), privacy: .public)")
                self.activity[suggestion.id] = nil
                self.fail("Couldn't skip “\(suggestion.title)”") { [weak self] in
                    self?.skip(suggestion, from: meeting)
                }
            }
        }
    }

    public func addAll(from meeting: Meeting, suggestions: [SuggestedTodo]) {
        let pending = suggestions.filter { display($0) == .pending }
        guard !pending.isEmpty else { return }
        clearFailure()
        for suggestion in pending {
            activity[suggestion.id] = .adding
        }
        Task { [weak self] in
            guard let self else { return }
            var failed = 0
            for suggestion in pending {
                let added = await self.send(add: suggestion, from: meeting)
                failed += added ? 0 : 1
            }
            guard failed > 0 else { return }
            let noun = failed == 1 ? "suggested to-do" : "suggested to-dos"
            self.fail("Couldn't add \(failed) \(noun) to Things") { [weak self] in
                self?.addAll(from: meeting, suggestions: suggestions)
            }
        }
    }

    public func retry() {
        guard let action = retryAction else { return }
        clearFailure()
        action()
    }

    func lookup(_ suggestion: SuggestionID, in meeting: MeetingID) -> (meeting: Meeting, suggestion: SuggestedTodo)? {
        guard let detail = detail(for: meeting),
              let item = detail.suggestions.first(where: { $0.id == suggestion }) else { return nil }
        return (detail.meeting, item)
    }

    private func send(add suggestion: SuggestedTodo, from meeting: Meeting) async -> Bool {
        let pipeline = pipeline
        let addTodo = addTodo
        do {
            let todo: TodoID
            if let known = created[suggestion.id] {
                todo = known
            } else {
                let draft = Self.draft(for: suggestion, from: meeting)
                todo = try await Deadline.run(within: timeout) { try await addTodo(draft) }
                created[suggestion.id] = todo
            }
            try await Deadline.run(within: timeout) {
                try await pipeline.setSuggestionState(.added(todo), of: suggestion.id, in: meeting.id)
            }
            created[suggestion.id] = nil
            settle(suggestion.id, as: .added)
            return true
        } catch {
            StateLog.state.error("Suggested to-do wasn't added: \(String(describing: error), privacy: .public)")
            activity[suggestion.id] = nil
            return false
        }
    }

    private func settle(_ suggestion: SuggestionID, as display: SuggestionDisplay) {
        activity[suggestion] = nil
        resolved[suggestion] = display
        lingering.insert(suggestion)
        if display == .added {
            addedCount += 1
        } else {
            skippedCount += 1
        }
        let linger = linger
        Task { [weak self] in
            try? await Task.sleep(for: linger)
            self?.lingering.remove(suggestion)
            self?.clampSelection()
        }
    }

    private func fail(_ message: String, retry: @escaping @MainActor () -> Void) {
        failure = message
        retryAction = retry
    }

    private func clearFailure() {
        failure = nil
        retryAction = nil
    }

    static func draft(for suggestion: SuggestedTodo, from meeting: Meeting) -> TodoDraft {
        let title: String
        switch suggestion.owner {
        case .me: title = suggestion.title
        case let .other(name): title = "\(name): \(suggestion.title)"
        }
        let link = "deck://meeting/\(meeting.id.rawValue)"
        return TodoDraft(title: title, notes: "From \(meeting.title)\n\(link)", when: .today, deadline: suggestion.due)
    }
}
