import Foundation

struct MeDetector: Sendable {
    var minimumScore = 0.55
    var minimumMargin = 0.12
    var minimumWindows = 8

    func scores(_ turns: [PieceTurn], envelope: LevelEnvelope) -> [String: Double] {
        var totals: [String: (sum: Double, count: Int)] = [:]
        for turn in turns {
            let spans = turn.words.isEmpty ? [(turn.start, turn.end)] : turn.words.map { ($0.start, $0.end) }
            for (start, end) in spans {
                let part = envelope.micDominance(from: start, to: end)
                let current = totals[turn.speaker] ?? (0, 0)
                totals[turn.speaker] = (current.sum + part.sum, current.count + part.count)
            }
        }
        return totals.compactMapValues { total in
            total.count >= minimumWindows ? total.sum / Double(total.count) : nil
        }
    }

    func me(from scores: [String: Double]) -> String? {
        let ranked = scores.sorted { $0.value > $1.value }
        guard let best = ranked.first, best.value >= minimumScore else { return nil }
        let runnerUp = ranked.dropFirst().first?.value ?? 0
        return best.value - runnerUp >= minimumMargin ? best.key : nil
    }
}
