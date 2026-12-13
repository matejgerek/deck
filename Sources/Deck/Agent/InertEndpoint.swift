import DeckCore
import Foundation

struct InertEndpoint: AgentEndpoint {
    func open(for run: AgentRunID) async throws(AgentRunError) -> AgentAccess {
        throw .endpointUnavailable
    }

    func revoke(_ run: AgentRunID) async {}
}
