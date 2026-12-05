import Foundation

struct GeminiPricing: Hashable, Sendable {
    var inputUSDPerMillion = 2.0
    var outputUSDPerMillion = 12.0
    var audioTokensPerSecond = 32.0
    var defaultOutputTokensPerMinute = 600.0
    var minimumOutputTokensPerMinute = 250.0

    func estimate(audioSeconds: Double, outputTokensPerMinute: Double?) -> Double {
        let input = audioSeconds * audioTokensPerSecond
        let perMinute = outputTokensPerMinute.map { max($0 * 1.3, minimumOutputTokensPerMinute) } ?? defaultOutputTokensPerMinute
        let output = audioSeconds / 60 * perMinute
        return cost(inputTokens: Int(input), outputTokens: Int(output))
    }

    func cost(inputTokens: Int, outputTokens: Int) -> Double {
        Double(inputTokens) * inputUSDPerMillion / 1_000_000 + Double(outputTokens) * outputUSDPerMillion / 1_000_000
    }
}
