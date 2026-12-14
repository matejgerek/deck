import Foundation
import SwiftUI

enum NotesText {
    private static let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)

    static func attributed(_ text: String, link: Color) -> AttributedString {
        var result = AttributedString(text)
        guard text.contains("."), let detector else { return result }
        let whole = NSRange(text.startIndex..., in: text)
        for match in detector.matches(in: text, range: whole) {
            guard let url = match.url, let range = Range(match.range, in: text),
                  let lower = AttributedString.Index(range.lowerBound, within: result),
                  let upper = AttributedString.Index(range.upperBound, within: result) else { continue }
            result[lower..<upper].link = url
            result[lower..<upper].foregroundColor = link
        }
        return result
    }

    static func clamped(_ text: String, lines limit: Int) -> (text: String, hidden: Int) {
        let lines = text.components(separatedBy: .newlines)
        guard lines.count > limit else { return (text, 0) }
        return (lines.prefix(limit).joined(separator: "\n"), lines.count - limit)
    }
}
