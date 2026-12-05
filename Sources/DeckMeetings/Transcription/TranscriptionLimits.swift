import Foundation

struct TranscriptionLimits: Hashable, Sendable {
    var pieceSeconds: Double
    var maximumPieceSeconds: Double
    var overlapSeconds: Double
    var maximumRequestBytes: Int
    var sampleRate: Double
    var bitRate: Int
}
