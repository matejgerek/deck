import Foundation

struct SpeakerMatcher: Sendable {
    var wordTolerance = 0.8

    func votes(previous: [PieceTurn], next: [PieceTurn], from start: Double, to end: Double) -> [String: [String: Double]] {
        let earlier = words(in: previous, from: start, to: end)
        let later = words(in: next, from: start, to: end)
        var votes: [String: [String: Double]] = [:]
        if !earlier.isEmpty, !later.isEmpty {
            var byKey: [String: [Int]] = [:]
            for index in earlier.indices {
                byKey[earlier[index].key, default: []].append(index)
            }
            var used = Set<Int>()
            for word in later {
                guard let candidates = byKey[word.key],
                      let match = candidates.first(where: { index in
                          !used.contains(index) && abs(earlier[index].time - word.time) <= wordTolerance
                      }) else { continue }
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
            .sorted { ($0.score, $1.raw, $1.target) > ($1.score, $0.raw, $0.target) }
        var mapping: [String: String] = [:]
        var taken = Set<String>()
        for pair in pairs where mapping[pair.raw] == nil && !taken.contains(pair.target) {
            mapping[pair.raw] = pair.target
            taken.insert(pair.target)
        }
        return mapping
    }

    private func words(in turns: [PieceTurn], from start: Double, to end: Double) -> [(key: String, time: Double, speaker: String)] {
        turns.flatMap { turn -> [(key: String, time: Double, speaker: String)] in
            guard turn.end >= start, turn.start <= end else { return [] }
            return turn.words.compactMap { word in
                guard word.middle >= start, word.middle <= end else { return nil }
                let key = WordKey.normalized(word.text)
                guard !key.isEmpty else { return nil }
                return (key, word.start, turn.speaker)
            }
        }
    }
}
