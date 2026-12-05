import Foundation

struct PieceTranscript: Codable, Hashable, Sendable {
    var turns: [PieceTurn]
    var usage: TranscriptionUsage
}
