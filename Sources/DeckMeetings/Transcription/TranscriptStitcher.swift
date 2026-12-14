import Foundation

struct TranscriptStitcher: Sendable {
    var matcher = SpeakerMatcher()
    static let sameSpeakerGap = 3.0
    static let longestMergedTurn = 60.0

    var mergeGap = sameSpeakerGap
    var longestTurn = longestMergedTurn
    var minimumCarryWords = 5
    var minimumCarryShare = 0.03
    var levelDisagreement = 0.3
    var micSide = 0.5

    func stitch(_ pieces: [StitchedPiece], envelope: LevelEnvelope? = nil) -> (turns: [PieceTurn], speakers: [String]) {
        var speakers: [String] = []
        var result: [PieceTurn] = []
        var previous: [PieceTurn] = []
        for (index, piece) in pieces.enumerated() {
            let shifted = piece.turns.map { $0.shifted(by: piece.start) }
            var mapping: [String: String] = [:]
            if index > 0 {
                let overlapStart = piece.start
                let overlapEnd = pieces[index - 1].end
                mapping = matcher.mapping(from: matcher.votes(previous: previous, next: shifted, from: overlapStart, to: overlapEnd))
                carryOver(into: &mapping, piece: shifted, previous: previous, envelope: envelope)
            }
            for turn in shifted where mapping[turn.speaker] == nil {
                let label = "speaker-\(speakers.count + 1)"
                speakers.append(label)
                mapping[turn.speaker] = label
            }
            let relabelled = shifted.map { turn in
                var turn = turn
                turn.speaker = mapping[turn.speaker] ?? turn.speaker
                return turn
            }
            let lower = index == 0 ? -Double.infinity : (piece.start + pieces[index - 1].end) / 2
            let upper = index == pieces.count - 1 ? Double.infinity : (pieces[index + 1].start + piece.end) / 2
            for turn in relabelled {
                guard let kept = Self.trim(turn, from: lower, to: upper) else { continue }
                append(kept, to: &result)
            }
            previous = relabelled
        }
        return (result, speakers)
    }

    // A speaker who stays quiet through the overlap gets no votes. Gemini finds only two or three voices per piece,
    // so an unmatched voice that still talks a lot is most likely someone from the previous piece: it is paired
    // with the most talkative unaccounted-for speaker there, on the same side (microphone or call) when the
    // levels are known. Labels with only a few words are usually a misattributed "yes" and are left alone.
    private func carryOver(
        into mapping: inout [String: String],
        piece: [PieceTurn],
        previous: [PieceTurn],
        envelope: LevelEnvelope?
    ) {
        let newWords = wordCounts(piece)
        let oldWords = wordCounts(previous)
        let unmatched = speaking(newWords).subtracting(mapping.keys)
        let unused = speaking(oldWords).subtracting(mapping.values)
        guard !unmatched.isEmpty, !unused.isEmpty else { return }
        let detector = MeDetector()
        let new = envelope.map { detector.scores(piece.filter { unmatched.contains($0.speaker) }, envelope: $0) } ?? [:]
        let old = envelope.map { detector.scores(previous.filter { unused.contains($0.speaker) }, envelope: $0) } ?? [:]
        var taken = Set<String>()
        for raw in unmatched.sorted(by: { (newWords[$0] ?? 0, $1) > (newWords[$1] ?? 0, $0) }) {
            let candidates = unused.subtracting(taken).filter { known in
                guard let score = new[raw], let earlier = old[known] else { return true }
                return abs(score - earlier) <= levelDisagreement && (score >= micSide) == (earlier >= micSide)
            }
            guard let known = candidates.max(by: { (oldWords[$0] ?? 0, $1) < (oldWords[$1] ?? 0, $0) }) else { continue }
            mapping[raw] = known
            taken.insert(known)
        }
    }

    private func wordCounts(_ turns: [PieceTurn]) -> [String: Int] {
        var words: [String: Int] = [:]
        for turn in turns {
            words[turn.speaker, default: 0] += max(turn.words.count, turn.text.split(separator: " ").count)
        }
        return words
    }

    private func speaking(_ words: [String: Int]) -> Set<String> {
        let total = words.values.reduce(0, +)
        let floor = max(Double(minimumCarryWords), Double(total) * minimumCarryShare)
        return Set(words.filter { Double($0.value) >= floor }.keys)
    }

    func merged(_ turns: [PieceTurn]) -> [PieceTurn] {
        var result: [PieceTurn] = []
        for turn in turns { append(turn, to: &result) }
        return result
    }

    private func append(_ turn: PieceTurn, to turns: inout [PieceTurn]) {
        guard let last = turns.last, last.speaker == turn.speaker, turn.start - last.end <= mergeGap,
              turn.end - last.start <= longestTurn, !last.words.isEmpty || !turn.words.isEmpty else {
            turns.append(turn)
            return
        }
        let idx = turns.count - 1
        turns[idx].end = max(last.end, turn.end)
        if turns[idx].text.isEmpty {
            turns[idx].text = turn.text
        } else if !turn.text.isEmpty {
            turns[idx].text.append(" ")
            turns[idx].text.append(turn.text)
        }
        turns[idx].words.append(contentsOf: turn.words)
    }

    static func trim(_ turn: PieceTurn, from lower: Double, to upper: Double) -> PieceTurn? {
        guard !turn.words.isEmpty else {
            return turn.middle >= lower && turn.middle < upper ? turn : nil
        }
        let kept = turn.words.filter { $0.middle >= lower && $0.middle < upper }
        guard let first = kept.first, let last = kept.last else { return nil }
        if kept.count == turn.words.count { return turn }
        var trimmed = turn
        trimmed.words = kept
        trimmed.start = first.start
        trimmed.end = last.end
        trimmed.text = kept.map(\.text).joined(separator: " ")
        return trimmed
    }
}
