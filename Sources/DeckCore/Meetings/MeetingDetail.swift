import Foundation

public struct MeetingDetail: Hashable, Sendable, Codable {
    public var meeting: Meeting
    public var summary: MeetingSummary?
    public var transcript: Transcript?
    public var suggestions: [SuggestedTodo]

    public init(meeting: Meeting, summary: MeetingSummary? = nil, transcript: Transcript? = nil, suggestions: [SuggestedTodo] = []) {
        self.meeting = meeting
        self.summary = summary
        self.transcript = transcript
        self.suggestions = suggestions
    }
}
