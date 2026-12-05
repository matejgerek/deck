import Foundation

public struct MeetingDraft: Hashable, Sendable, Codable {
    public var title: String
    public var start: Date
    public var event: EventID?
    public var people: [String]

    public init(title: String, start: Date, event: EventID? = nil, people: [String] = []) {
        self.title = title
        self.start = start
        self.event = event
        self.people = people
    }
}
