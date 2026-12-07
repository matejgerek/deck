import Foundation

public struct RecordingRateChange: Hashable, Sendable, Codable {
    public var at: Date
    public var sampleRate: Double
    public var reason: String
    public var measuredRate: Double?

    public init(at: Date, sampleRate: Double, reason: String, measuredRate: Double? = nil) {
        self.at = at
        self.sampleRate = sampleRate
        self.reason = reason
        self.measuredRate = measuredRate
    }
}
