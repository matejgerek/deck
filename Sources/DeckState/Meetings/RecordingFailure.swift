import DeckCore
import Foundation

public enum RecordingFailure: Hashable, Sendable {
    case start(reason: String)
    case stop
    case processing(PipelineStep, reason: String)
}
