import Foundation

public struct Spending: Hashable, Sendable, Codable {
    public var thisMonth: CostBreakdown?
    public var allTime: CostBreakdown?

    public init(thisMonth: CostBreakdown? = nil, allTime: CostBreakdown? = nil) {
        self.thisMonth = thisMonth
        self.allTime = allTime
    }
}
