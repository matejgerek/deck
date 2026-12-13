import DeckCore
import DeckState
import Foundation

@MainActor
struct IDResolver {
    let stores: AgentStores

    private static let confirmLimit: Duration = .seconds(10)

    func raw(_ kind: AgentIDKind, _ text: String) async throws(IDProblem) -> String {
        let parsed = try parse(kind, text)
        if let raw = try known(kind, parsed.code, text) { return raw }
        await scan(kind)
        if let raw = try known(kind, parsed.code, text) { return raw }
        throw IDProblem("no \(kind.noun) has that id; \(kind.noun) ids are listed by \(kind.lister)")
    }

    func parse(_ kind: AgentIDKind, _ text: String) throws(IDProblem) -> IDText {
        guard let parsed = IDText(text) else {
            let example = "\(kind.rawValue):\(Self.example)"
            throw IDProblem("\"\(text)\" isn't a \(kind.noun) id. Use one such as \(example), listed by \(kind.lister).")
        }
        if let other = parsed.kind, other != kind {
            throw IDProblem("\(text) is a \(other.noun) id, but this needs a \(kind.noun) id such as \(kind.rawValue):\(Self.example).")
        }
        return parsed
    }

    func todo(_ text: String) async throws(IDProblem) -> TodoID {
        let id = TodoID(try await raw(.todo, text))
        if let real = stores.today.realID(for: id) { return real }
        let today = stores.today
        let confirmed = try? await Deadline.run(
            within: Self.confirmLimit,
            orThrow: { AgentError.timedOut },
            { await today.confirmedID(of: id) }
        )
        guard let real = confirmed else {
            throw IDProblem("That to-do is still being added or adding it failed; check get_todos before using \(text).")
        }
        return real
    }

    func meeting(_ text: String) async throws(IDProblem) -> MeetingID {
        MeetingID(try await raw(.meeting, text))
    }

    func event(_ text: String) async throws(IDProblem) -> EventID {
        EventID(try await raw(.event, text))
    }

    private func known(_ kind: AgentIDKind, _ code: String, _ text: String) throws(IDProblem) -> String? {
        guard !stores.ids.isShared(kind, code: code) else {
            throw IDProblem("\(text) belongs to more than one \(kind.noun), so Deck won't guess. Find the \(kind.noun) by title "
                + "with \(kind.lister); if it still shows this id, say you couldn't change it.")
        }
        return stores.ids.raw(kind, code: code)
    }

    private func scan(_ kind: AgentIDKind) async {
        switch kind {
        case .todo: await scanTodos()
        case .project, .area, .heading: await scanPlaces()
        case .event: await scanEvents()
        case .meeting, .suggestion: await scanMeetings()
        }
    }

    private func scanTodos() async {
        for todo in stores.todayTodos() { _ = stores.ids.todo(todo.id) }
        let library = stores.library
        let found = try? await stores.read {
            let open = try await library.todos(matching: TodoQuery())
            let logged = try await library.todos(matching: TodoQuery(list: .logbook))
            return open + logged
        }
        for todo in found ?? [] { _ = stores.ids.todo(todo.id) }
    }

    private func scanPlaces() async {
        let library = stores.library
        guard let places = try? await stores.read({ try await library.places() }) else { return }
        PlaceIndex(places: places).register(in: stores.ids)
    }

    private func scanEvents() async {
        let calendar = stores.sources.calendar
        let clock = stores.clock
        guard let start = clock.today.adding(days: -7, calendar: clock.calendar).flatMap(clock.interval)?.start,
              let end = clock.today.adding(days: 14, calendar: clock.calendar).flatMap(clock.interval)?.end else { return }
        let events = try? await stores.read { try await calendar.events(in: DateInterval(start: start, end: end)) }
        for event in events ?? [] { _ = stores.ids.event(event.id) }
    }

    private func scanMeetings() async {
        let pipeline = stores.pipeline
        let meetings = try? await stores.read { try await pipeline.meetings() }
        for meeting in meetings ?? [] { _ = stores.ids.meeting(meeting.id) }
    }

    private static let example = "K3M9QX"
}
