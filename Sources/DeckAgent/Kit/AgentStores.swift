import DeckCore
import DeckState
import Foundation

@MainActor
final class AgentStores {
    let board: AgentBoard
    let sources: AgentSources
    let activity: ActivityTracker
    let moves: RecentMoves
    let ids: AgentIDs
    let writes: LibraryWrites
    let clock: AgentClock
    let readTimeout: Duration

    init(
        board: AgentBoard,
        sources: AgentSources,
        activity: ActivityTracker,
        moves: RecentMoves,
        clock: AgentClock,
        readTimeout: Duration = .seconds(5)
    ) {
        self.board = board
        self.sources = sources
        self.activity = activity
        self.moves = moves
        self.clock = clock
        self.readTimeout = readTimeout
        ids = AgentIDs()
        writes = LibraryWrites(today: board.today, library: sources.library)
    }

    var today: TodayStore { board.today }
    var schedule: ScheduleStore { board.schedule }
    var meetings: MeetingsStore { board.meetings }
    var library: any TodoLibrary { sources.library }
    var pipeline: any MeetingPipeline { sources.pipeline }

    func read<Value: Sendable>(_ operation: @escaping @Sendable () async throws -> Value) async throws(AgentError) -> Value {
        do {
            return try await Deadline.run(within: readTimeout, orThrow: { AgentError.timedOut }, operation)
        } catch let error as AgentError {
            throw error
        } catch {
            AgentLog.logger.error("A read for the agent failed: \(String(describing: error), privacy: .public)")
            throw .unavailable(String(describing: error))
        }
    }

    func todayTodos() -> [Todo] {
        guard let list = today.currentList else { return [] }
        return (list.today + list.evening + list.done).map(\.todo)
    }

    func todayItem(_ id: TodoID) -> TodayItem? {
        guard let list = today.currentList else { return nil }
        return (list.today + list.evening + list.done).first { $0.id == id }
    }
}
