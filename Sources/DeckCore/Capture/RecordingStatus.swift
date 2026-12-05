import Foundation

public struct RecordingStatus: Hashable, Sendable, Codable {
    public var isRecording: Bool
    public var elapsed: Duration
    public var micLevel: Double
    public var systemLevel: Double
    public var warnings: Set<RecordingWarning>

    public init(
        isRecording: Bool,
        elapsed: Duration = .zero,
        micLevel: Double = 0,
        systemLevel: Double = 0,
        warnings: Set<RecordingWarning> = []
    ) {
        self.isRecording = isRecording
        self.elapsed = elapsed
        self.micLevel = micLevel
        self.systemLevel = systemLevel
        self.warnings = warnings
    }

    public static let idle = RecordingStatus(isRecording: false)
}
