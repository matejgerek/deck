import Foundation

public struct CostBreakdown: Hashable, Sendable, Codable {
    public var transcriptUSD: Double?
    public var summaryUSD: Double?

    public init(transcriptUSD: Double? = nil, summaryUSD: Double? = nil) {
        self.transcriptUSD = transcriptUSD
        self.summaryUSD = summaryUSD
    }

    public var totalUSD: Double {
        (transcriptUSD ?? 0) + (summaryUSD ?? 0)
    }
}
