import Foundation

public struct MeetingDetail: Hashable, Sendable, Codable {
    public var meeting: Meeting
    public var summary: MeetingSummary?
    public var transcript: Transcript?
    public var suggestions: [SuggestedTodo]
    public var cost: CostBreakdown?

    public init(
        meeting: Meeting,
        summary: MeetingSummary? = nil,
        transcript: Transcript? = nil,
        suggestions: [SuggestedTodo] = [],
        cost: CostBreakdown? = nil
    ) {
        self.meeting = meeting
        self.summary = summary
        self.transcript = transcript
        self.suggestions = suggestions
        self.cost = cost
    }
}
