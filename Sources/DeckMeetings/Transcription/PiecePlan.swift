import Foundation

struct PiecePlan: Hashable, Sendable {
    var index: Int
    var start: Double
    var end: Double
    var baseKey: String
    var speechSeconds: Double?

    func piece(vocabulary: TranscriptionVocabulary = TranscriptionVocabulary()) -> TranscriptionPiece {
        TranscriptionPiece(
            index: index,
            start: start,
            end: end,
            key: PieceKey.hinted(baseKey, vocabulary: vocabulary),
            vocabulary: vocabulary
        )
    }
}
