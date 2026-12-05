import Foundation

public struct TranscriptWord: Hashable, Sendable, Codable {
    public var text: String
    public var start: Duration
    public var end: Duration

    public init(text: String, start: Duration, end: Duration) {
        self.text = text
        self.start = start
        self.end = end
    }
}
