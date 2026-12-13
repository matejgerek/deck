import DeckCore
import Foundation

struct InertRunner: AgentRunner {
    func run(_ request: AgentRequest) async throws(AgentRunError) -> AgentReply {
        throw .endpointUnavailable
    }
}
