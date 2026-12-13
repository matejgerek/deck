import DeckCore
import Foundation

public struct ScheduleDay: Hashable, Sendable {
    public var events: [CalendarEvent]
    public var calendars: [CalendarID: CalendarInfo]
    public var now: Date
    public var calendarOrder: [CalendarID]

    public init(events: [CalendarEvent], calendars: [CalendarID: CalendarInfo], now: Date, calendarOrder: [CalendarID] = []) {
        self.events = events
        self.calendars = calendars
        self.now = now
        self.calendarOrder = calendarOrder
    }

    init(events: [CalendarEvent], calendars: [CalendarInfo], now: Date) {
        self.init(
            events: events,
            calendars: Dictionary(calendars.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first }),
            now: now,
            calendarOrder: calendars.map(\.id)
        )
    }
}
