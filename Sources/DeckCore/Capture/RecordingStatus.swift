import Foundation

public struct RecordingStatus: Hashable, Sendable, Codable {
    public var isRecording: Bool
    public var elapsed: Duration
    public var micLevel: Double
    public var systemLevel: Double
    public var warnings: Set<RecordingWarning>
    public var inConversation: Bool

    public init(
        isRecording: Bool,
        elapsed: Duration = .zero,
        micLevel: Double = 0,
        systemLevel: Double = 0,
        warnings: Set<RecordingWarning> = [],
        inConversation: Bool = false
    ) {
        self.isRecording = isRecording
        self.elapsed = elapsed
        self.micLevel = micLevel
        self.systemLevel = systemLevel
        self.warnings = warnings
        self.inConversation = inConversation
    }

    public static let idle = RecordingStatus(isRecording: false)
}
