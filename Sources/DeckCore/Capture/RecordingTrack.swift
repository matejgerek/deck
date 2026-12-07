import Foundation

public struct RecordingTrack: Hashable, Sendable, Codable {
    public var channel: String
    public var initialSampleRate: Double?
    public var rateChanges: [RecordingRateChange]
    public var zeroFilledFrames: Int
    public var droppedFrames: Int

    public init(
        channel: String,
        initialSampleRate: Double? = nil,
        rateChanges: [RecordingRateChange] = [],
        zeroFilledFrames: Int = 0,
        droppedFrames: Int = 0
    ) {
        self.channel = channel
        self.initialSampleRate = initialSampleRate
        self.rateChanges = rateChanges
        self.zeroFilledFrames = zeroFilledFrames
        self.droppedFrames = droppedFrames
    }
}
