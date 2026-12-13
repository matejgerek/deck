import Foundation

public protocol MeetingPipeline: Sendable {
    var changes: AsyncStream<Void> { get }
    var stepReports: AsyncStream<PipelineStepReport> { get }
    var health: Health { get async }
    func newMeeting(_ draft: MeetingDraft) async throws -> Meeting
    func process(_ meeting: MeetingID) async
    func resumePending() async
    func retry(_ step: PipelineStep, of meeting: MeetingID) async
    func meetings() async throws -> [Meeting]
    func meeting(_ id: MeetingID) async throws -> MeetingDetail
    func setSuggestionState(_ state: SuggestionState, of suggestion: SuggestionID, in meeting: MeetingID) async throws
    func search(_ text: String) async throws -> [MeetingSearchHit]
    func renameSpeaker(_ name: String, to newName: String, in meeting: MeetingID) async throws
    func discard(_ meeting: MeetingID) async throws -> URL?
    func restore(_ meeting: MeetingID, from trashed: URL?) async throws
    func spending() async -> Spending
}
