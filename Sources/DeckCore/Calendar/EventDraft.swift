import Foundation

public struct EventDraft: Hashable, Sendable, Codable {
    public var title: String
    public var start: Date
    public var end: Date
    public var calendar: CalendarID
    public var notes: String

    public init(title: String, start: Date, end: Date, calendar: CalendarID, notes: String = "") {
        self.title = title
        self.start = start
        self.end = end
        self.calendar = calendar
        self.notes = notes
    }
}
