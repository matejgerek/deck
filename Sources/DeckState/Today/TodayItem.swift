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
    public var estimate: String? { todo.tags.first(where: Self.isEstimate) }
    public var tags: [String] { todo.tags.filter { !Self.isEstimate($0) } }
    public var place: String? { todo.project ?? todo.area }
    public var meeting: MeetingReference? { MeetingReference.split(todo.notes).reference }

    public var estimateMinutes: Int? {
        guard let estimate, let unit = estimate.last, let count = Int(estimate.dropLast()) else { return nil }
        return unit == "h" ? count * 60 : count
    }

    static func isEstimate(_ tag: String) -> Bool {
        guard let unit = tag.last, unit == "m" || unit == "h" else { return false }
        let digits = tag.dropLast()
        return !digits.isEmpty && digits.allSatisfy(\.isNumber)
    }
}
