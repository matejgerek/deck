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
        add(selected.suggestion, from: selected.meeting, surface: "column")
    }

    public func skipSelected() {
        guard let selected = selectedSuggestion else { return }
        skip(selected.suggestion, from: selected.meeting, surface: "column")
    }

    public func addAllSelected() {
        guard let group = selectedGroup else { return }
        addAll(from: group.meeting, suggestions: group.suggestions, surface: "column")
    }

    @discardableResult
    public func addSuggestion(_ index: Int, of meeting: MeetingID, title: String? = nil, place: TodoPlace? = nil) -> IntentOutcome {
        guard let found = suggestion(index, of: meeting) else { return Self.unknownSuggestion }
        return add(found.suggestion, from: found.meeting, surface: nil, title: title, place: place)
    }

    @discardableResult
    public func skipSuggestion(_ index: Int, of meeting: MeetingID) -> IntentOutcome {
        guard let found = suggestion(index, of: meeting) else { return Self.unknownSuggestion }
        return skip(found.suggestion, from: found.meeting, surface: nil)
    }

    public func index(of suggestion: SuggestionID, in meeting: MeetingID) -> Int? {
        detail(for: meeting)?.suggestions.firstIndex { $0.id == suggestion }
    }

    @discardableResult
    public func add(
        _ suggestion: SuggestedTodo,
        from meeting: Meeting,
        surface: String? = "column",
        title: String? = nil,
        place: TodoPlace? = nil
    ) -> IntentOutcome {
        guard display(suggestion) == .pending else { return Self.handled(suggestion) }
        clearFailure()
        inFlight[suggestion.id] = .adding
        let shown = title ?? suggestion.title
        let line = "Added from \(meeting.title): \(shown)"
        if ActivityOrigin.current?.run != nil {
            var undo: (@MainActor () -> Void)?
            if removeTodo != nil {
                undo = { [weak self] in self?.undoAdd(suggestion.id, in: meeting.id) }
            }
            actions?.done(line, event: "suggestion.decided", undo: undo)
        }
        let started = activity.now()
        Task { [weak self] in
            guard let self else { return }
            let added = await self.send(add: suggestion, from: meeting, title: title, place: place)
            self.logDecision("added", suggestion, in: meeting, surface: surface, bulk: false, started: started, ok: added)
            guard !added else { return }
            self.fail("Couldn't add “\(shown)”") { [weak self] in
                self?.add(suggestion, from: meeting, surface: surface, title: title, place: place)
            }
        }
        return .ok(line)
    }

    @discardableResult
    public func skip(_ suggestion: SuggestedTodo, from meeting: Meeting, surface: String? = "column") -> IntentOutcome {
        guard display(suggestion) == .pending else { return Self.handled(suggestion) }
        clearFailure()
        inFlight[suggestion.id] = .skipping
        let line = "Skipped from \(meeting.title): \(suggestion.title)"
        if ActivityOrigin.current?.run != nil {
            actions?.done(line, event: "suggestion.decided") { [weak self] in self?.undoSkip(suggestion.id, in: meeting.id) }
        }
        let pipeline = pipeline
        let started = activity.now()
        Task { [weak self] in
            guard let self else { return }
            do {
                try await Deadline.run(within: self.timeout) {
                    try await pipeline.setSuggestionState(.skipped, of: suggestion.id, in: meeting.id)
                }
                self.logDecision("skipped", suggestion, in: meeting, surface: surface, bulk: false, started: started, ok: true)
                self.settle(suggestion.id, as: .skipped)
            } catch {
                StateLog.state.error("Suggested to-do wasn't skipped: \(String(describing: error), privacy: .public)")
                self.logDecision("skipped", suggestion, in: meeting, surface: surface, bulk: false, started: started, ok: false)
                self.inFlight[suggestion.id] = nil
                self.fail("Couldn't skip “\(suggestion.title)”") { [weak self] in
                    self?.skip(suggestion, from: meeting, surface: surface)
                }
            }
        }
        return .ok(line)
    }

    public func addAll(from meeting: Meeting, suggestions: [SuggestedTodo], surface: String? = "column") {
        let pending = suggestions.filter { display($0) == .pending }
        guard !pending.isEmpty else { return }
        clearFailure()
        for suggestion in pending {
            inFlight[suggestion.id] = .adding
        }
        let started = activity.now()
        Task { [weak self] in
            guard let self else { return }
            var failed = 0
            for suggestion in pending {
                let added = await self.send(add: suggestion, from: meeting, title: nil, place: nil)
                self.logDecision("added", suggestion, in: meeting, surface: surface, bulk: true, started: started, ok: added)
                failed += added ? 0 : 1
            }
            guard failed > 0 else { return }
            let noun = failed == 1 ? "suggested to-do" : "suggested to-dos"
            self.fail("Couldn't add \(failed) \(noun)") { [weak self] in
                self?.addAll(from: meeting, suggestions: suggestions, surface: surface)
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

    private func suggestion(_ index: Int, of meeting: MeetingID) -> (meeting: Meeting, suggestion: SuggestedTodo)? {
        guard let detail = detail(for: meeting), detail.suggestions.indices.contains(index) else { return nil }
        return (detail.meeting, detail.suggestions[index])
    }

    private func send(add suggestion: SuggestedTodo, from meeting: Meeting, title: String?, place: TodoPlace?) async -> Bool {
        let place = place ?? chosenPlaces[suggestion.id]?.place
        let pipeline = pipeline
        let addTodo = addTodo
        do {
            let todo: TodoID
            if let known = created[suggestion.id] {
                todo = known
            } else {
                let draft = Self.draft(for: suggestion, from: meeting, title: title, place: place)
                todo = try await Deadline.run(within: writeTimeout) { try await addTodo(draft) }
                created[suggestion.id] = todo
                logCreated(todo, draft: draft)
            }
            try await Deadline.run(within: timeout) {
                try await pipeline.setSuggestionState(.added(todo), of: suggestion.id, in: meeting.id)
            }
            created[suggestion.id] = nil
            addedTodos[suggestion.id] = todo
            settle(suggestion.id, as: .added)
            if undoRequested.remove(suggestion.id) != nil {
                revertAdd(suggestion.id, todo: todo, in: meeting.id)
            }
            return true
        } catch {
            StateLog.state.error("Suggested to-do wasn't added: \(String(describing: error), privacy: .public)")
            inFlight[suggestion.id] = nil
            undoRequested.remove(suggestion.id)
            return false
        }
    }

    func settle(_ suggestion: SuggestionID, as display: SuggestionDisplay) {
        inFlight[suggestion] = nil
        chosenPlaces[suggestion] = nil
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

    func fail(_ message: String, retry: @escaping @MainActor () -> Void) {
        failure = message
        retryAction = retry
    }

    private func clearFailure() {
        failure = nil
        retryAction = nil
    }

    static func draft(for suggestion: SuggestedTodo, from meeting: Meeting, title: String? = nil, place: TodoPlace? = nil) -> TodoDraft {
        let shown: String
        switch (title, suggestion.owner) {
        case let (title?, _): shown = title
        case (nil, .me): shown = suggestion.title
        case let (nil, .other(name)): shown = "\(name): \(suggestion.title)"
        }
        let reference = MeetingReference(title: meeting.title, id: meeting.id)
        return TodoDraft(title: shown, notes: reference.block, when: .anytime, deadline: suggestion.due, place: place)
    }

    private static func handled(_ suggestion: SuggestedTodo) -> IntentOutcome {
        .refused("That suggested to-do was already handled: \(suggestion.title)")
    }

    private static let unknownSuggestion = IntentOutcome.refused(
        "There's no pending suggested to-do with that number; read the meeting again for the current list"
    )
}
