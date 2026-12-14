import Foundation

struct FillerFilter: Sendable {
    static let fillers: Set<String> = ["eh", "ehm", "em", "hm", "hmm", "mhm", "mm", "uh", "uhm", "um", "umm", "ee", "eee", "öh", "ähm"]
    static var stretched: Regex<Substring> { /^(?:e{2,}|e+h+|e+h*m+|h+m+|m{2,}|m+h+m+|u+h+m*|u+m+)$/ }
    static let sentenceEnds: Set<Character> = [".", "?", "!", "…"]
    private static let trimSet = CharacterSet.punctuationCharacters.union(.symbols).union(.whitespaces)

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
        let bare = token.lowercased().trimmingCharacters(in: Self.trimSet)
        guard !bare.isEmpty else { return false }
        return Self.fillers.contains(bare) || bare.wholeMatch(of: Self.stretched) != nil
    }

    private func clean(_ turn: PieceTurn) -> (PieceTurn?, Int) {
        if turn.words.isEmpty {
            let tokens = turn.text.split(separator: " ").map(String.init)
            let kept = keep(tokens).map(\.text)
            guard kept.count != tokens.count else { return (turn, 0) }
            guard !kept.isEmpty else { return (nil, tokens.count) }
            var cleaned = turn
            cleaned.text = kept.joined(separator: " ")
            return (cleaned, tokens.count - kept.count)
        }
        let kept = keep(turn.words.map(\.text))
        guard kept.count != turn.words.count else { return (turn, 0) }
        let removed = turn.words.count - kept.count
        guard let first = kept.first, let last = kept.last else { return (nil, removed) }
        var cleaned = turn
        cleaned.words = kept.map { item in
            let word = turn.words[item.index]
            return PieceWord(text: item.text, start: word.start, end: word.end)
        }
        cleaned.start = turn.words[first.index].start
        cleaned.end = turn.words[last.index].end
        cleaned.text = kept.map(\.text).joined(separator: " ")
        return (cleaned, removed)
    }

    private func keep(_ tokens: [String]) -> [(index: Int, text: String)] {
        var kept: [(index: Int, text: String)] = []
        var capitalizeNext = false
        for (index, token) in tokens.enumerated() {
            if isFiller(token) {
                if index == 0 || capitalizeNext || kept.last.map({ endsSentence($0.text) }) == true {
                    capitalizeNext = token.first?.isUppercase == true
                }
                if let ending = token.last, Self.sentenceEnds.contains(ending), let previous = kept.last,
                   let tail = previous.text.last, !tail.isPunctuation {
                    kept[kept.count - 1].text = previous.text + String(ending)
                    capitalizeNext = true
                }
                continue
            }
            if capitalizeNext, let head = token.first, head.isLowercase {
                kept.append((index, head.uppercased() + token.dropFirst()))
            } else {
                kept.append((index, token))
            }
            capitalizeNext = false
        }
        return kept
    }

    private func endsSentence(_ token: String) -> Bool {
        token.last.map { Self.sentenceEnds.contains($0) } ?? true
    }
}
