import Foundation

struct SpeakerMatcher: Sendable {
    var wordTolerance = 0.8

    func votes(previous: [PieceTurn], next: [PieceTurn], from start: Double, to end: Double) -> [String: [String: Double]] {
        let earlier = words(in: previous, from: start, to: end)
        let later = words(in: next, from: start, to: end)
        var votes: [String: [String: Double]] = [:]
        if !earlier.isEmpty, !later.isEmpty {
            var used = Set<Int>()
            for word in later {
                let match = earlier.indices.first { index in
                    !used.contains(index) && earlier[index].key == word.key && abs(earlier[index].time - word.time) <= wordTolerance
                }
                guard let match else { continue }
                used.insert(match)
                votes[word.speaker, default: [:]][earlier[match].speaker, default: 0] += 1
            }
        }
        if votes.isEmpty {
            for turn in next where turn.end > start && turn.start < end {
                for other in previous where other.end > start && other.start < end {
                    let shared = min(turn.end, other.end, end) - max(turn.start, other.start, start)
                    if shared > 0 {
                        votes[turn.speaker, default: [:]][other.speaker, default: 0] += shared
                    }
                }
            }
        }
        return votes
    }

    func mapping(from votes: [String: [String: Double]]) -> [String: String] {
        let pairs = votes.flatMap { raw, targets in targets.map { (raw: raw, target: $0.key, score: $0.value) } }
            .sorted { ($0.score, $1.raw) > ($1.score, $0.raw) }
        var mapping: [String: String] = [:]
        var taken = Set<String>()
        for pair in pairs where mapping[pair.raw] == nil && !taken.contains(pair.target) {
            mapping[pair.raw] = pair.target
            taken.insert(pair.target)
        }
        return mapping
    }

    private func words(in turns: [PieceTurn], from start: Double, to end: Double) -> [(key: String, time: Double, speaker: String)] {
        turns.flatMap { turn in
            turn.words.compactMap { word in
                let key = WordKey.normalized(word.text)
                guard !key.isEmpty, word.middle >= start, word.middle <= end else { return nil }
                return (key, word.start, turn.speaker)
            }
        }
    }
}
