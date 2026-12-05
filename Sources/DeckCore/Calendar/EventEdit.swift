import Foundation

public struct EventEdit: Hashable, Sendable, Codable {
    public var event: EventID
    public var title: String?
    public var start: Date?
    public var end: Date?
    public var calendar: CalendarID?

    public init(event: EventID, title: String? = nil, start: Date? = nil, end: Date? = nil, calendar: CalendarID? = nil) {
        self.event = event
        self.title = title
        self.start = start
        self.end = end
        self.calendar = calendar
    }
}
