import DeckCore
import Foundation

struct LocalTodo: Hashable, Sendable {
    var todo: Todo
    var draft: TodoDraft
    var realID: TodoID?
    var createdAt: Date?
    var isUndone = false

    var id: TodoID { realID ?? todo.id }
}
