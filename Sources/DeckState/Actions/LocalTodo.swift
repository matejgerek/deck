import DeckCore
import Foundation

struct LocalTodo: Hashable, Sendable {
    var todo: Todo
    var draft: TodoDraft
    var realID: TodoID?
    var createdAt: Date?
    var isUndone = false
    var corr: String?

    var showsOnBoard: Bool {
        switch draft.when {
        case .today, .evening, .anytime: true
        case .tomorrow, .date, .someday: false
        }
    }

    var id: TodoID { realID ?? todo.id }
}
