import Foundation

public struct Meeting: Identifiable, Hashable, Sendable, Codable {
    public let id: MeetingID
    public var title: String
    public var start: Date
    public var duration: Duration?
    public var event: EventID?
    public var people: [String]
    public var languages: [String]
    public var state: MeetingState
    public var pendingSuggestions: Int
    public var audioFolder: URL

    public init(
        id: MeetingID,
        title: String,
        start: Date,
        duration: Duration? = nil,
        event: EventID? = nil,
        people: [String] = [],
        languages: [String] = [],
        state: MeetingState = .ready,
        pendingSuggestions: Int = 0,
        audioFolder: URL
    ) {
        self.id = id
        self.title = title
        self.start = start
        self.duration = duration
        self.event = event
        self.people = people
        self.languages = languages
        self.state = state
        self.pendingSuggestions = pendingSuggestions
        self.audioFolder = audioFolder
    }
}
