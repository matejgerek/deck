import Foundation

public enum RecordingPhase: String, Hashable, Sendable, Codable {
    case recording
    case finished
    case recovered
}
