import DeckCore
import Foundation

struct SpendEntry: Codable, Hashable, Sendable {
    var date: Date
    var key: String
    var model: String
    var audioSeconds: Double
    var estimateUSD: Double?
    var costUSD: Double
    var inputTokens: Int
    var outputTokens: Int
    var meeting: MeetingID?
    var step: PipelineStep?
    var provider: SpendProvider?
    var basis: CostBasis?
}
