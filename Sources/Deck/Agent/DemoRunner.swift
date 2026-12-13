import DeckCore
import Foundation

struct DemoRunner: AgentRunner {
    let script: DemoScript

    func run(_ request: AgentRequest) async throws(AgentRunError) -> AgentReply {
        try await script.perform(request)
    }
}
