import Foundation

struct ClaudeUsage: Hashable, Sendable {
    var costUSD: Double
    var model: String?
    var inputTokens: Int
    var outputTokens: Int

    static func parse(_ output: Data) -> ClaudeUsage? {
        guard let root = (try? JSONSerialization.jsonObject(with: output)) as? [String: Any],
              let cost = (root["total_cost_usd"] as? NSNumber)?.doubleValue else { return nil }
        let usage = root["usage"] as? [String: Any] ?? [:]
        let input = ["input_tokens", "cache_creation_input_tokens", "cache_read_input_tokens"]
            .map { (usage[$0] as? NSNumber)?.intValue ?? 0 }
            .reduce(0, +)
        let models = (root["modelUsage"] as? [String: Any] ?? [:]).compactMap { name, value -> (String, Double)? in
            guard let fields = value as? [String: Any] else { return nil }
            return (name, (fields["costUSD"] as? NSNumber)?.doubleValue ?? 0)
        }
        return ClaudeUsage(
            costUSD: cost,
            model: models.max { $0.1 < $1.1 }?.0,
            inputTokens: input,
            outputTokens: (usage["output_tokens"] as? NSNumber)?.intValue ?? 0
        )
    }
}
