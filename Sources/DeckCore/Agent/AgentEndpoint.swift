import Foundation

public protocol AgentEndpoint: Sendable {
    func open(for run: AgentRunID) async throws(AgentRunError) -> AgentAccess
    func revoke(_ run: AgentRunID) async
}
