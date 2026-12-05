import DeckCore
import Foundation

struct JobRow: Hashable, Sendable {
    var meeting: MeetingID
    var step: PipelineStep
    var status: JobStatus
    var attempts: Int
    var lastError: String?
    var nextRetry: Date? = nil
}
