import Foundation

enum SentenceSplitter {
    static func sentences(_ text: String) -> [String] {
        var result: [String] = []
        text.enumerateSubstrings(in: text.startIndex..., options: [.bySentences, .localized]) { substring, _, _, _ in
            let sentence = (substring ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if !sentence.isEmpty { result.append(sentence) }
        }
        return result.isEmpty && !text.isEmpty ? [text] : result
    }
}
