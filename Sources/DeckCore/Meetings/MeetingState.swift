import Foundation

public enum MeetingState: Hashable, Sendable, Codable {
    case recording
    case queued(PipelineStep)
    case processing(PipelineStep)
    case ready
    case failed(PipelineStep, reason: String)
}
