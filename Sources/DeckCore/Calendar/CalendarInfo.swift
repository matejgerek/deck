import Foundation

public struct CalendarInfo: Identifiable, Hashable, Sendable, Codable {
    public let id: CalendarID
    public var title: String
    public var source: String
    public var color: CalendarColor
    public var isWritable: Bool

    public init(id: CalendarID, title: String, source: String, color: CalendarColor, isWritable: Bool) {
        self.id = id
        self.title = title
        self.source = source
        self.color = color
        self.isWritable = isWritable
    }
}
