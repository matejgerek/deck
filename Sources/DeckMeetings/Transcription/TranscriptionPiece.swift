import Foundation

struct TranscriptionPiece: Hashable, Sendable {
    var index: Int
    var start: Double
    var end: Double
    var key: String
    var languages: [String] = []

    var duration: Double { end - start }
}
