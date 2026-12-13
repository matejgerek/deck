import DeckCore
import Foundation

extension ThingsTodoProvider {
    @discardableResult
    public func apply(_ mutation: TodoMutation, to todo: TodoID) async throws -> TodoWriteReport {
        let id = todo.rawValue
        guard let state = try await state(of: id), !state.isHeading else { throw ThingsError.todoNotFound(id) }
        if case let .move(.project(project, heading?)) = mutation { try await checkHeading(heading, in: project) }
        return try await write(mutation, to: state)
    }

    public func create(_ draft: TodoDraft) async throws -> TodoID {
        if case let .project(project, heading?) = draft.place { try await checkHeading(heading, in: project) }
        try await ensureTags(draft.tags)
        return TodoID(try await createSerially(title: draft.title, isProject: false, command: .add(draft)))
    }

    func write(_ mutation: TodoMutation, to state: ThingsTodoState) async throws -> TodoWriteReport {
        let id = state.uuid
        let (today, tomorrow) = days()
        if case let .edit(edit) = mutation, let tags = edit.tags { try await ensureTags(tags) }
        let token = try await authToken()
        var attempts: [ThingsWriteAttempt] = []
        if mutation != .trash, let token,
           let command = ThingsURLCommand.update(mutation, of: state, token: token, today: today, tomorrow: tomorrow) {
            attempts.append(.url(command))
        }
        if let script = ThingsAppleScript.fallback(for: mutation, of: state, today: today) {
            attempts.append(.script(script))
            if mutation == .trash { attempts.append(.script(script)) }
        }
        guard !attempts.isEmpty else {
            throw token == nil ? ThingsError.authTokenMissing : ThingsError.unsupported(String(describing: mutation))
        }
        let expectation = ThingsExpectation(mutation: mutation, today: today, tomorrow: tomorrow, notesBefore: state.notes)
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

    func createSerially(title: String, isProject: Bool, command: ThingsURLCommand) async throws -> String {
        let previous = createChain
        let work = Task {
            await previous?.value
            return try await createConfirmed(title: title, isProject: isProject, command: command)
        }
        createChain = Task { _ = try? await work.value }
        return try await work.value
    }

    private func createConfirmed(title: String, isProject: Bool, command: ThingsURLCommand) async throws -> String {
        let excluded = Set(try await ids(titled: title, isProject: isProject)).union(claimedIDs)
        // No AppleScript fallback: while Things stalls it queues both and both land, so a retry duplicates the item.
        let window = confirmationWindow() + .seconds(7)
        try await perform(.url(command))
        let clock = ContinuousClock()
        let deadline = clock.now + window
        while true {
            if let id = try await ids(titled: title, isProject: isProject).first(where: { !excluded.contains($0) }) {
                claimedIDs.insert(id)
                return id
            }
            guard clock.now < deadline else { break }
            try await Task.sleep(for: .milliseconds(100))
        }
        log.error("Things didn't confirm URL \(command.command, privacy: .public) within \(window, privacy: .public)")
        throw ThingsError.writeNotConfirmed("URL \(command.command)")
    }

    func checkHeading(_ heading: HeadingID, in project: ProjectID) async throws {
        guard let state = try await state(of: heading.rawValue), state.isHeading, !state.trashed,
              state.project == project.rawValue else {
            throw ThingsError.headingNotInProject(heading.rawValue)
        }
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

    func confirmationWindow() -> Duration {
        ThingsURLOpener.isThingsRunning ? .seconds(3) : .seconds(10)
    }

    func days() -> (today: Day, tomorrow: Day) {
        let today = Day(now(), calendar: calendar)
        return (today, today.adding(days: 1, calendar: calendar) ?? today)
    }
}
