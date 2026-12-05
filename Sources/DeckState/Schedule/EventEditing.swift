import DeckCore
import Foundation

public struct EventEditing: Hashable, Sendable {
    public var event: CalendarEvent
    public var start: Date
    public var minutes: Int
    public var calendarName: String?
    public var color: CalendarColor?

    public var end: Date { start.addingTimeInterval(TimeInterval(minutes * 60)) }
}
