import Foundation

struct PieceAttempt: Sendable {
    var plan: PiecePlan
    var piece: TranscriptionPiece
    var transcript: PieceTranscript
    var coverage: PieceCoverage
    var usage: TranscriptionUsage
    var cachedHits = 0
    var requests = 0
    var retried = false

    var incomplete: IncompletePiece? {
        guard coverage.isThin else { return nil }
        return IncompletePiece(start: plan.start, end: plan.end, speechSeconds: coverage.speechSeconds ?? 0, words: coverage.words)
    }
}
