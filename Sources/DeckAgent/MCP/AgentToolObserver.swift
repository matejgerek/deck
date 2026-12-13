import DeckCore
import Foundation

public struct AgentToolObserver: Sendable {
    public var isLive: @MainActor @Sendable (AgentRunID) -> Bool
    public var began: @MainActor @Sendable (AgentRunID, _ action: String, _ target: ActivityTarget?) -> Void
    public var ended: @MainActor @Sendable (AgentRunID) -> Void

    public init(
        isLive: @escaping @MainActor @Sendable (AgentRunID) -> Bool,
        began: @escaping @MainActor @Sendable (AgentRunID, _ action: String, _ target: ActivityTarget?) -> Void,
        ended: @escaping @MainActor @Sendable (AgentRunID) -> Void
    ) {
        self.isLive = isLive
        self.began = began
        self.ended = ended
    }

    public static let silent = AgentToolObserver(isLive: { _ in true }, began: { _, _, _ in }, ended: { _ in })
}
