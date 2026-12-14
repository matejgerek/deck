import Foundation

enum SentenceSplitter {
    static func sentences(_ text: String) -> [String] {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return [] }
        if isSingleSentence(trimmed) { return [trimmed] }
        var result: [String] = []
        trimmed.enumerateSubstrings(in: trimmed.startIndex..., options: [.bySentences, .localized]) { substring, _, _, _ in
            let sentence = (substring ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            if !sentence.isEmpty { result.append(sentence) }
        }
        return result.isEmpty ? [trimmed] : result
    }

    private static func isSingleSentence(_ text: String) -> Bool {
        let end = text.index(before: text.endIndex)
        var index = text.startIndex
        while index < end {
            switch text[index] {
            case ".", "?", "!", "…", "\n", "\r": return false
            default: index = text.index(after: index)
            }
        }
        return true
    }
}
