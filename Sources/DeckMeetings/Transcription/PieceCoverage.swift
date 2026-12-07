import Foundation

struct PieceCoverage: Hashable, Sendable {
    var speechSeconds: Double?
    var words: Int
    var isThin: Bool

    var wordsPerSpeechMinute: Double? {
        guard let speechSeconds, speechSeconds > 0 else { return nil }
        return Double(words) / (speechSeconds / 60)
    }
}
