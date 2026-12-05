import DeckCore
import Foundation

public actor FixtureCalendarProvider: CalendarProvider {
    private let failure: FixtureFailure
    private let broadcaster = Broadcaster<Void>()
    private let infos: [CalendarInfo]
    private var stored: [CalendarEvent]
    private var created = 0

    init(events: [CalendarEvent], calendars: [CalendarInfo], failure: FixtureFailure) {
        self.stored = events
        self.infos = calendars
        self.failure = failure
    }

    public nonisolated var changes: AsyncStream<Void> { broadcaster.stream() }

    public var health: Health {
        switch failure {
        case .none: .ok
        case .unavailable:
            .unavailable(
                reason: "Deck can't read your calendars",
                fix: HealthFix(
                    title: "Open Privacy & Security › Calendars",
                    url: URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars")
                )
            )
        case .failing: .degraded(reason: "Simulated failure")
        }
    }

    public func events(in interval: DateInterval) async throws -> [CalendarEvent] {
        try check()
        return stored
            .filter { $0.end > interval.start && $0.start < interval.end }
            .sorted { $0.start < $1.start }
    }

    public func calendars() async throws -> [CalendarInfo] {
        try check()
        return infos
    }

    public func update(_ edit: EventEdit, span: EditSpan) async throws {
        try check()
        guard let index = stored.firstIndex(where: { $0.id == edit.event }) else { throw FixtureError.notFound }
        if let title = edit.title { stored[index].title = title }
        if let start = edit.start { stored[index].start = start }
        if let end = edit.end { stored[index].end = end }
        if let calendar = edit.calendar { stored[index].calendar = calendar }
        broadcaster.send(())
    }

    public func create(_ draft: EventDraft) async throws -> EventID {
        try check()
        created += 1
        let id = EventID("fixture-event-\(created)")
        stored.append(CalendarEvent(id: id, title: draft.title, start: draft.start, end: draft.end, calendar: draft.calendar))
        broadcaster.send(())
        return id
    }

    public func delete(_ event: EventID, span: EditSpan) async throws {
        try check()
        stored.removeAll { $0.id == event }
        broadcaster.send(())
    }

    private func check() throws {
        switch failure {
        case .none: return
        case .unavailable: throw FixtureError.unavailable
        case .failing: throw FixtureError.simulatedFailure
        }
    }
}
