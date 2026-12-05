import Foundation

public struct MeetingSearchHit: Hashable, Sendable, Codable {
    public var meeting: Meeting
    public var sentence: String

    public init(meeting: Meeting, sentence: String) {
        self.meeting = meeting
        self.sentence = sentence
    }
}
