import DeckCore
import Foundation

public struct ScheduleEntry: Identifiable, Hashable, Sendable {
    public var event: CalendarEvent
    public var color: CalendarColor?
    public var phase: EventPhase
    public var minutesUntil: Int?

    public var id: EventID { event.id }
    public var isDeclined: Bool { event.myRSVP == .declined }
    public var isTentative: Bool { event.myRSVP == .tentative }
    public var people: [String] { event.attendees.filter { !$0.isMe }.map(\.name) }
}
