import Foundation

struct TranscriptStitcher: Sendable {
    var matcher = SpeakerMatcher()
    var mergeGap = 1.0

    func stitch(_ pieces: [StitchedPiece]) -> (turns: [PieceTurn], speakers: [String]) {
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
