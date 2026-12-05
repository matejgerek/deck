import Foundation

public struct RecordingSegment: Hashable, Sendable, Codable {
    public var index: Int
    public var file: String
    public var startedAt: Date
    public var duration: Double

    public init(index: Int, file: String, startedAt: Date, duration: Double) {
        self.index = index
        self.file = file
        self.startedAt = startedAt
        self.duration = duration
    }
}
