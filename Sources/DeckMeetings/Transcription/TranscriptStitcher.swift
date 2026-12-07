import Foundation

struct TranscriptStitcher: Sendable {
    var matcher = SpeakerMatcher()
    var mergeGap = 1.0
    var minimumCarryWords = 5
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

    // A speaker who stays quiet through the overlap gets no votes. Speakers of the previous piece who are still
    // unaccounted for are paired with the new piece's unmatched ones when that is unambiguous: one on each side, or
    // one on each side once the levels have split them into the microphone and the call. Labels with only a few
    // words are usually a misattributed "yes" and are left out so they don't block the pairing.
    private func carryOver(
        into mapping: inout [String: String],
        piece: [PieceTurn],
        previous: [PieceTurn],
        envelope: LevelEnvelope?
    ) {
        let unmatched = speaking(piece).subtracting(mapping.keys)
        let unused = speaking(previous).subtracting(mapping.values)
        guard !unmatched.isEmpty, unmatched.count == unused.count else { return }
        guard let envelope else {
            if let raw = unmatched.first, let known = unused.first, unmatched.count == 1 { mapping[raw] = known }
            return
        }
        let detector = MeDetector()
        let new = detector.scores(piece.filter { unmatched.contains($0.speaker) }, envelope: envelope)
        let old = detector.scores(previous.filter { unused.contains($0.speaker) }, envelope: envelope)
        if unmatched.count == 1, let raw = unmatched.first, let known = unused.first {
            if let score = new[raw], let earlier = old[known], abs(score - earlier) > levelDisagreement { return }
            mapping[raw] = known
            return
        }
        for onMic in [true, false] {
            let raws = unmatched.filter { label in new[label].map { score in (score >= micSide) == onMic } ?? false }
            let knowns = unused.filter { label in old[label].map { score in (score >= micSide) == onMic } ?? false }
            guard raws.count == 1, knowns.count == 1, let raw = raws.first, let known = knowns.first else { continue }
            mapping[raw] = known
        }
    }

    private func speaking(_ turns: [PieceTurn]) -> Set<String> {
        var words: [String: Int] = [:]
        for turn in turns {
            words[turn.speaker, default: 0] += max(turn.words.count, turn.text.split(separator: " ").count)
        }
        return Set(words.filter { $0.value >= minimumCarryWords }.keys)
    }

    private func append(_ turn: PieceTurn, to turns: inout [PieceTurn]) {
        guard var last = turns.last, last.speaker == turn.speaker, turn.start - last.end <= mergeGap,
              !last.words.isEmpty || !turn.words.isEmpty else {
            turns.append(turn)
            return
        }
        last.end = max(last.end, turn.end)
        last.text = [last.text, turn.text].filter { !$0.isEmpty }.joined(separator: " ")
        last.words += turn.words
        turns[turns.count - 1] = last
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
