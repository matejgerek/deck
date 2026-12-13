import DeckCore
import Foundation

public struct TodoDetail: Hashable, Sendable {
    public var todo: TodoID
    public var field: DetailField

    public static func fields(for todo: Todo) -> [DetailField] {
        var fields: [DetailField] = [.title, .notes]
        if todo.kind == .todo, !todo.checklistItems.isEmpty { fields.append(.checklist) }
        fields.append(.when)
        if todo.kind == .todo { fields.append(.project) }
        fields += [.deadline, .tags]
        if MeetingReference.split(todo.notes).reference != nil { fields.append(.meeting) }
        return fields
    }
}
