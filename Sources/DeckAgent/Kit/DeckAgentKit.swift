import DeckCore
import DeckState
import Foundation

@MainActor
public final class DeckAgentKit {
    public let server: MCPServer
    public let systemPrompt = AgentPrompt.system
    public let instructions = AgentPrompt.instructions
    private let stores: AgentStores

    public init(
        board: AgentBoard,
        sources: AgentSources,
        activity: ActivityTracker,
        moves: RecentMoves,
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        stores = AgentStores(
            board: board,
            sources: sources,
            activity: activity,
            moves: moves,
            clock: AgentClock(now: now, calendar: .current)
        )
        server = MCPServer(stores: stores)
    }

    public func screenText() -> String {
        ScreenText(stores: stores).build()
    }
}
