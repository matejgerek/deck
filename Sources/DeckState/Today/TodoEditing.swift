import DeckCore
import Foundation

public enum TodoEditing: Hashable, Sendable {
    case title(TodoID)
    case newTodo
    case notes(TodoID)
    case tags(TodoID)
    case checklistItem(TodoID)

    public var todo: TodoID? {
        switch self {
        case let .title(id), let .notes(id), let .tags(id), let .checklistItem(id): id
        case .newTodo: nil
        }
    }
}
