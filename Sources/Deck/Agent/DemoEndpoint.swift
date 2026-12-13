import DeckCore
import Foundation

struct DemoEndpoint: AgentEndpoint {
    func open(for run: AgentRunID) async throws(AgentRunError) -> AgentAccess {
        guard let url = URL(string: "http://127.0.0.1:9/mcp") else { throw .endpointUnavailable }
        return AgentAccess(url: url, token: run.rawValue)
    }

    func revoke(_ run: AgentRunID) async {}
}
