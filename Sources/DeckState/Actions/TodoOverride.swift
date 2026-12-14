import DeckCore
import Foundation

struct TodoOverride: Hashable, Sendable {
    var todo: Todo
    var sentAt: Date?

    func isSatisfied(by base: Todo) -> Bool {
        base.status == todo.status && base.isEvening == todo.isEvening && base.isInToday == todo.isInToday
            && base.title == todo.title
            && Self.trimmed(base.notes) == Self.trimmed(todo.notes)
            && Set(base.tags.map { $0.lowercased() }) == Set(todo.tags.map { $0.lowercased() })
            && base.deadline == todo.deadline
            && base.projectID == todo.projectID && base.areaID == todo.areaID
            && base.checklistItems.count >= todo.checklistItems.count
    }

    private static func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
