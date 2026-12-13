import Foundation

public struct AgentRequest: Hashable, Sendable {
    public var run: AgentRunID
    public var prompt: String
    public var systemPrompt: String
    public var access: AgentAccess
    public var model: String
    public var effort: String

    public init(
        run: AgentRunID,
        prompt: String,
        systemPrompt: String,
        access: AgentAccess,
        model: String = "sonnet",
        effort: String = "low"
    ) {
        self.run = run
        self.prompt = prompt
        self.systemPrompt = systemPrompt
        self.access = access
        self.model = model
        self.effort = effort
    }
}
