import Foundation

public protocol AgentRunner: Sendable {
    func run(_ request: AgentRequest) async throws(AgentRunError) -> AgentReply
    func warm(_ request: AgentRequest) async
    func discard(_ run: AgentRunID) async
}

public extension AgentRunner {
    func warm(_ request: AgentRequest) async {}
    func discard(_ run: AgentRunID) async {}
}
