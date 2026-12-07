import Foundation

// Conversation runs at roughly 100-160 words per minute of speech, and the 0.5 s level windows count short
// pauses as speech, so a healthy piece lands near 80-130 words per speech-active minute even for slow speakers.
// A piece far below that, with enough speech to judge, lost audio in transcription. Quiet pieces are never
// judged: under a minimum of speech-active time there is nothing to compare against.
struct CoverageCheck: Hashable, Sendable {
    var minimumSpeechSeconds = 45.0
    var minimumWordsPerSpeechMinute = 35.0
    var relativeLevel: Float = 0.1
    var levelFloor: Float = 0.003

    func speechSeconds(in envelope: LevelEnvelope, from start: Double, to end: Double) -> Double {
        let micGate = max(levelFloor, envelope.micSpeechLevel * relativeLevel)
        let systemGate = max(levelFloor, envelope.systemSpeechLevel * relativeLevel)
        let first = max(0, Int(start / LevelEnvelope.window))
        let last = min(max(envelope.mic.count, envelope.system.count), Int((end / LevelEnvelope.window).rounded(.up)))
        guard first < last else { return 0 }
        var active = 0
        for index in first..<last {
            let mic = index < envelope.mic.count ? envelope.mic[index] : 0
            let system = index < envelope.system.count ? envelope.system[index] : 0
            if mic >= micGate || system >= systemGate { active += 1 }
        }
        return Double(active) * LevelEnvelope.window
    }

    func evaluate(_ transcript: PieceTranscript, speechSeconds: Double?) -> PieceCoverage {
        let words = transcript.wordCount
        guard let speechSeconds, speechSeconds >= minimumSpeechSeconds else {
            return PieceCoverage(speechSeconds: speechSeconds, words: words, isThin: false)
        }
        let rate = Double(words) / (speechSeconds / 60)
        return PieceCoverage(speechSeconds: speechSeconds, words: words, isThin: rate < minimumWordsPerSpeechMinute)
    }
}
