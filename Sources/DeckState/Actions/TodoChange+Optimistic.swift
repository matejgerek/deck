import DeckCore
import Foundation

extension TodoChange: OptimisticChange {
    static func isSatisfied(_ todo: Todo, by base: Todo) -> Bool {
        base.status == todo.status && base.isEvening == todo.isEvening && base.isInToday == todo.isInToday
            && base.title == todo.title
            && trimmed(base.notes) == trimmed(todo.notes)
            && Set(base.tags.map { $0.lowercased() }) == Set(todo.tags.map { $0.lowercased() })
            && base.deadline == todo.deadline
            && base.projectID == todo.projectID && base.areaID == todo.areaID && base.headingID == todo.headingID
            && base.checklistItems.count >= todo.checklistItems.count
    }

    private static func trimmed(_ text: String) -> String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }
}
