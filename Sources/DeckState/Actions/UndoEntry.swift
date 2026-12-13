import DeckCore
import Foundation

enum UndoEntry {
    case single(UndoStep)
    case run(AgentRunID)

    var run: AgentRunID? {
        if case let .run(id) = self { return id }
        return nil
    }
}
