import Foundation

public struct TranscriptLine: Hashable, Sendable, Codable {
    public var speaker: Speaker
    public var start: Duration
    public var end: Duration
    public var text: String
    public var words: [TranscriptWord]

    public init(speaker: Speaker, start: Duration, end: Duration, text: String, words: [TranscriptWord] = []) {
        self.speaker = speaker
        self.start = start
        self.end = end
        self.text = text
        self.words = words
    }
}
