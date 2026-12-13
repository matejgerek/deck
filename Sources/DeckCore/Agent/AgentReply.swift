import Foundation

public struct AgentReply: Hashable, Sendable, Codable {
    public var text: String
    public var isError: Bool
    public var costUSD: Double?
    public var duration: Duration
    public var turns: Int

    public init(text: String, isError: Bool = false, costUSD: Double? = nil, duration: Duration = .zero, turns: Int = 0) {
        self.text = text
        self.isError = isError
        self.costUSD = costUSD
        self.duration = duration
        self.turns = turns
    }
}
