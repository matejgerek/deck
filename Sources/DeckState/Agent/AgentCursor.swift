import DeckCore
import Foundation

public struct AgentCursor: Hashable, Sendable {
    public var target: ActivityTarget
    public var label: String

    public init(target: ActivityTarget, label: String) {
        self.target = target
        self.label = label
    }
}
