import DeckCore
import Foundation

struct AgentActiveRun {
    let id: AgentRunID
    let request: String
    let started: Date
    var task: Task<Void, Never>?
    var toolCalls = 0
}
