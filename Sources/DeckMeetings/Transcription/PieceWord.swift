import Foundation

struct PieceWord: Codable, Hashable, Sendable {
    var text: String
    var start: Double
    var end: Double

    func shifted(by offset: Double) -> PieceWord {
        PieceWord(text: text, start: start + offset, end: end + offset)
    }

    var middle: Double { (start + end) / 2 }
}
