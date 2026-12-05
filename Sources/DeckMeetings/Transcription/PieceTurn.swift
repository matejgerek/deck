import Foundation

struct PieceTurn: Codable, Hashable, Sendable {
    var speaker: String
    var start: Double
    var end: Double
    var text: String
    var language: String?
    var words: [PieceWord]

    func shifted(by offset: Double) -> PieceTurn {
        PieceTurn(
            speaker: speaker,
            start: start + offset,
            end: end + offset,
            text: text,
            language: language,
            words: words.map { $0.shifted(by: offset) }
        )
    }

    var middle: Double { (start + end) / 2 }
}
