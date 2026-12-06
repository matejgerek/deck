import DeckCore
import Foundation

public struct TodoDetail: Hashable, Sendable {
    public var todo: TodoID
    public var field: DetailField

    public static func fields(for todo: Todo) -> [DetailField] {
        var fields: [DetailField] = [.title, .notes]
        if todo.kind == .todo, !todo.checklistItems.isEmpty { fields.append(.checklist) }
        fields += [.when, .deadline, .tags]
        if MeetingReference.split(todo.notes).reference != nil { fields.append(.meeting) }
        return fields
    }
}
