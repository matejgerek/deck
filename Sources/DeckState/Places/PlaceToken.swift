import Foundation

struct PlaceToken: Hashable, Sendable {
    var text: String
    var filter: String

    static func typed(_ text: String, after previous: String) -> PlaceToken? {
        guard text.count > previous.count, let last = text.last, !last.isWhitespace else { return nil }
        let start = text.lastIndex(where: \.isWhitespace).map(text.index(after:)) ?? text.startIndex
        let word = text[start...]
        guard word.hasPrefix("@") else { return nil }
        return PlaceToken(text: String(text[..<start]), filter: String(word.dropFirst()))
    }
}
