import DeckCore
import Foundation

public struct RecordingSession: Hashable, Sendable {
    public var title: String
    public var event: EventID?
    public var people: [String]
    public var meeting: MeetingID?
    public var started: Date
    public var length: Duration

    public init(
        title: String,
        event: EventID? = nil,
        people: [String] = [],
        meeting: MeetingID? = nil,
        started: Date,
        length: Duration = .zero
    ) {
        self.title = title
        self.event = event
        self.people = people
        self.meeting = meeting
        self.started = started
        self.length = length
    }
}
