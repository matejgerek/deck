import DeckCore
import Foundation

enum LibraryInverse {
    static func todo(_ mutation: TodoMutation, original: Todo) -> TodoMutation? {
        switch mutation {
        case .complete, .cancel: return .reopen
        case .reopen: return original.status == .canceled ? .cancel : .complete
        case .trash: return nil
        case .schedule:
            if original.isEvening { return .schedule(.evening) }
            return original.when.map { .schedule($0) }
        case let .edit(edit):
            let inverse = edit.inverse(of: original)
            return inverse.isEmpty ? nil : .edit(inverse)
        case .move: return .move(original.place)
        }
    }

    static func project(_ mutation: ProjectMutation, original: Project) -> ProjectMutation? {
        switch mutation {
        case .complete, .cancel: return .reopen
        case .reopen: return original.status == .canceled ? .cancel : .complete
        case .schedule: return original.when.map(ProjectMutation.schedule)
        case let .edit(edit):
            return .edit(ProjectEdit(
                title: edit.title.map { _ in original.title },
                notes: edit.notes.map { _ in original.notes },
                deadline: edit.deadline.map { _ in original.deadline.map(DeadlineChange.set) ?? .clear }
            ))
        case .move: return .move(toArea: original.areaID)
        }
    }
}
