import DeckCore
import Foundation

public struct TodayItem: Identifiable, Hashable, Sendable {
    public var todo: Todo
    public var isLingering: Bool
    public var isFresh: Bool
    public var hasNotes: Bool
    public var isNew = false

    public var id: TodoID { todo.id }
    public var isDone: Bool { todo.status != .open }
    public var tags: [String] { todo.tags }
    public var place: String? { todo.project ?? todo.area }
    public var meeting: MeetingReference? { MeetingReference.split(todo.notes).reference }
}
