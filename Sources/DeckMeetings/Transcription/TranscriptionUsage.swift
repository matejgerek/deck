import Foundation

struct TranscriptionUsage: Codable, Hashable, Sendable {
    var audioSeconds: Double
    var inputTokens: Int
    var outputTokens: Int
    var costUSD: Double
    var requestSeconds: Double
    var cached: Bool

    static let zero = TranscriptionUsage(audioSeconds: 0, inputTokens: 0, outputTokens: 0, costUSD: 0, requestSeconds: 0, cached: false)

    static func += (lhs: inout TranscriptionUsage, rhs: TranscriptionUsage) {
        lhs = lhs + rhs
    }

    static func + (lhs: TranscriptionUsage, rhs: TranscriptionUsage) -> TranscriptionUsage {
        TranscriptionUsage(
            audioSeconds: lhs.audioSeconds + rhs.audioSeconds,
            inputTokens: lhs.inputTokens + rhs.inputTokens,
            outputTokens: lhs.outputTokens + rhs.outputTokens,
            costUSD: lhs.costUSD + rhs.costUSD,
            requestSeconds: lhs.requestSeconds + rhs.requestSeconds,
            cached: lhs.cached && rhs.cached
        )
    }
}
