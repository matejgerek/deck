import DeckCore
import Foundation

public enum TodoEditing: Hashable, Sendable {
    case title(TodoID)
    case newTodo
}
