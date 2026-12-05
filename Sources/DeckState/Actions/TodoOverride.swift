import DeckCore
import Foundation

struct TodoOverride: Hashable, Sendable {
    var todo: Todo
    var sentAt: Date?

    func isSatisfied(by base: Todo) -> Bool {
        base.status == todo.status && base.isEvening == todo.isEvening && base.title == todo.title
    }
}
