import Foundation

struct FillerFilter: Sendable {
    static let fillers: Set<String> = ["eh", "ehm", "em", "hm", "hmm", "mhm", "mm", "uh", "uhm", "um", "umm", "ee", "eee", "öh", "ähm"]
    static var stretched: Regex<Substring> { /^(?:e{2,}|e+h+|e+h*m+|h+m+|m{2,}|m+h+m+|u+h+m*|u+m+)$/ }
    static let sentenceEnds: Set<Character> = [".", "?", "!", "…"]

    func clean(_ turns: [PieceTurn]) -> (turns: [PieceTurn], removed: Int) {
        var removed = 0
        var result: [PieceTurn] = []
        for turn in turns {
            let (cleaned, count) = clean(turn)
            removed += count
            if let cleaned { result.append(cleaned) }
        }
        return (result, removed)
    }

    func isFiller(_ token: String) -> Bool {
        let bare = token.lowercased().trimmingCharacters(in: .punctuationCharacters.union(.symbols).union(.whitespaces))
        guard !bare.isEmpty else { return false }
        return Self.fillers.contains(bare) || bare.wholeMatch(of: Self.stretched) != nil
    }

    private func clean(_ turn: PieceTurn) -> (PieceTurn?, Int) {
        if turn.words.isEmpty {
            let tokens = turn.text.split(separator: " ").map(String.init)
            let kept = keep(tokens)
            guard kept.count != tokens.count else { return (turn, 0) }
            guard !kept.isEmpty else { return (nil, tokens.count) }
            var cleaned = turn
            cleaned.text = kept.joined(separator: " ")
            return (cleaned, tokens.count - kept.count)
        }
        let texts = keep(turn.words.map(\.text))
        let keptWords = turn.words.filter { !isFiller($0.text) }
        guard keptWords.count != turn.words.count else { return (turn, 0) }
        let removed = turn.words.count - keptWords.count
        guard let first = keptWords.first, let last = keptWords.last, keptWords.count == texts.count else { return (nil, removed) }
        var cleaned = turn
        cleaned.words = zip(keptWords, texts).map { PieceWord(text: $1, start: $0.start, end: $0.end) }
        cleaned.start = first.start
        cleaned.end = last.end
        cleaned.text = texts.joined(separator: " ")
        return (cleaned, removed)
    }

    private func keep(_ tokens: [String]) -> [String] {
        var kept: [String] = []
        var capitalizeNext = false
        for (index, token) in tokens.enumerated() {
            if isFiller(token) {
                if index == 0 || capitalizeNext || kept.last.map(endsSentence) == true {
                    capitalizeNext = token.first?.isUppercase == true
                }
                if let ending = token.last, Self.sentenceEnds.contains(ending), let previous = kept.last,
                   let tail = previous.last, !tail.isPunctuation {
                    kept[kept.count - 1] = previous + String(ending)
                    capitalizeNext = true
                }
                continue
            }
            if capitalizeNext, let head = token.first, head.isLowercase {
                kept.append(head.uppercased() + token.dropFirst())
            } else {
                kept.append(token)
            }
            capitalizeNext = false
        }
        return kept
    }

    private func endsSentence(_ token: String) -> Bool {
        token.last.map { Self.sentenceEnds.contains($0) } ?? true
    }
}
