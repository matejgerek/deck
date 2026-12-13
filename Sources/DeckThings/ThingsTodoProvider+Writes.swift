import DeckCore
import Foundation

extension ThingsTodoProvider {
    @discardableResult
    public func apply(_ mutation: TodoMutation, to todo: TodoID) async throws -> TodoWriteReport {
        try rejectUnimplemented(mutation)
        let id = todo.rawValue
        guard let state = try await state(of: id) else { throw ThingsError.todoNotFound(id) }
        let (today, tomorrow) = days()
        if case let .edit(edit) = mutation, let tags = edit.tags { try await ensureTags(tags) }
        var attempts: [ThingsWriteAttempt] = []
        if mutation != .trash, let token = try await authToken(),
           let command = ThingsURLCommand.update(mutation, of: state, token: token, today: today, tomorrow: tomorrow) {
            attempts.append(.url(command))
        }
        if let script = ThingsAppleScript.fallback(for: mutation, of: id, today: today) {
            attempts.append(.script(script))
            if mutation == .trash { attempts.append(.script(script)) }
        }
        guard !attempts.isEmpty else { throw ThingsError.authTokenMissing }
        let expectation = ThingsExpectation(mutation: mutation, today: today, tomorrow: tomorrow)
        var failure: ThingsError?
        let clock = ContinuousClock()
        let started = clock.now
        for (index, attempt) in attempts.enumerated() {
            let window = confirmationWindow()
            do {
                try await perform(attempt)
            } catch let error as ThingsError {
                log.error("\(attempt.name, privacy: .public) failed: \(String(describing: error), privacy: .public)")
                failure = error
                continue
            }
            if try await confirm(id, within: window, expectation.isMet) {
                return TodoWriteReport(path: attempt.path, attempts: index + 1, confirmTime: clock.now - started)
            }
            log.notice("Things didn't confirm \(attempt.name, privacy: .public) within \(window, privacy: .public)")
        }
        throw failure ?? ThingsError.writeNotConfirmed(attempts.last?.name ?? "write")
    }

    public func create(_ draft: TodoDraft) async throws -> TodoID {
        if draft.place != nil { throw ThingsError.notImplemented("create in a place") }
        if !draft.checklist.isEmpty { throw ThingsError.notImplemented("create with a checklist") }
        try await ensureTags(draft.tags)
        let existing = Set(try await todoIDs(titled: draft.title))
        // No AppleScript fallback: while Things stalls it queues both and both land, so a retry duplicates the to-do.
        let window = confirmationWindow() + .seconds(7)
        try await perform(.url(.add(draft)))
        if let id = try await newTodo(titled: draft.title, excluding: existing, within: window) { return TodoID(id) }
        log.error("Things didn't confirm URL add within \(window, privacy: .public)")
        throw ThingsError.writeNotConfirmed("URL add")
    }

    private func rejectUnimplemented(_ mutation: TodoMutation) throws {
        if case .move = mutation { throw ThingsError.notImplemented("move") }
        if case let .edit(edit) = mutation, edit.appendNotes != nil { throw ThingsError.notImplemented("append notes") }
    }

    private func perform(_ attempt: ThingsWriteAttempt) async throws {
        switch attempt {
        case let .url(command):
            guard let url = command.url else { throw ThingsError.urlNotOpened }
            try await ThingsURLOpener.open(url)
        case let .script(script):
            _ = try await script.run()
        }
    }

    func confirm(
        _ id: String,
        within window: Duration,
        _ isMet: @Sendable (ThingsTodoState) -> Bool
    ) async throws -> Bool {
        let clock = ContinuousClock()
        let deadline = clock.now + window
        while true {
            if let state = try await state(of: id), isMet(state) { return true }
            guard clock.now < deadline else { return false }
            try await Task.sleep(for: .milliseconds(100))
        }
    }

    private func newTodo(titled title: String, excluding existing: Set<String>, within window: Duration) async throws -> String? {
        let clock = ContinuousClock()
        let deadline = clock.now + window
        while true {
            if let id = try await todoIDs(titled: title).first(where: { !existing.contains($0) }) { return id }
            guard clock.now < deadline else { return nil }
            try await Task.sleep(for: .milliseconds(100))
        }
    }

    private func ensureTags(_ tags: [String]) async throws {
        guard !tags.isEmpty else { return }
        let known = Set(try await tagTitles().map { $0.lowercased() })
        let missing = tags.filter { !known.contains($0.lowercased()) }
        guard !missing.isEmpty else { return }
        log.info("Creating \(missing.count, privacy: .public) missing Things tags")
        for tag in missing {
            _ = try await ThingsAppleScript.makeTag(tag).run()
        }
    }

    private func confirmationWindow() -> Duration {
        ThingsURLOpener.isThingsRunning ? .seconds(3) : .seconds(10)
    }

    func days() -> (today: Day, tomorrow: Day) {
        let today = Day(now(), calendar: calendar)
        return (today, today.adding(days: 1, calendar: calendar) ?? today)
    }
}
