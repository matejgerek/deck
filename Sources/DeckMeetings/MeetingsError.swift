import DeckCore
import Foundation

public enum MeetingsError: Error, Hashable, Sendable {
    case meetingNotFound(MeetingID)
    case suggestionNotFound(SuggestionID)
    case noAudio
    case audioUnreadable(String)
    case audioExportFailed(String)
    case missingTranscript
    case missingAPIKey
    case budgetExceeded(estimateUSD: Double, spentUSD: Double, capUSD: Double)
    case requestFailed(status: Int, message: String)
    case invalidResponse(String)
    case emptyTranscript
    case timedOut(PipelineStep)
    case claudeNotFound
    case extractorFailed(String)
    case storage(String)
}
