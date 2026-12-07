import Foundation

struct PieceTranscript: Codable, Hashable, Sendable {
    var turns: [PieceTurn]
    var usage: TranscriptionUsage

    var wordCount: Int {
        turns.reduce(0) { $0 + ($1.words.isEmpty ? $1.text.split(whereSeparator: \.isWhitespace).count : $1.words.count) }
    }
}
