import Foundation

public protocol AgentRunner: Sendable {
    func run(_ request: AgentRequest) async throws(AgentRunError) -> AgentReply
}
