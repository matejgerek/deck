import DeckCore
import Foundation

public struct AgentServices: Sendable {
    public var dictation: any Dictation
    public var runner: any AgentRunner
    public var endpoint: any AgentEndpoint

    public init(dictation: any Dictation, runner: any AgentRunner, endpoint: any AgentEndpoint) {
        self.dictation = dictation
        self.runner = runner
        self.endpoint = endpoint
    }
}
