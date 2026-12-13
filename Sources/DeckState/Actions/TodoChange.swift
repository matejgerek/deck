import DeckCore
import Foundation

public enum TodoChange: Hashable, Sendable {
    case complete
    case reopen
    case cancel
    case evening
    case today
    case edit(TodoEdit)
    case move(TodoPlace, title: String?)

    var mutation: TodoMutation {
        switch self {
        case .complete: .complete
        case .reopen: .reopen
        case .cancel: .cancel
        case .evening: .schedule(.evening)
        case .today: .schedule(.today)
        case let .edit(edit): .edit(edit)
        case let .move(place, _): .move(place)
        }
    }

    func applied(to todo: Todo) -> Todo {
        var changed = todo
        switch self {
        case .complete: changed.status = .completed
        case .reopen: changed.status = .open
        case .cancel: changed.status = .canceled
        case .evening: changed.isEvening = true
        case .today: changed.isEvening = false
        case let .edit(edit): changed = edit.applied(to: todo)
        case let .move(place, title):
            changed.headingID = nil
            changed.heading = nil
            switch place {
            case .noProjectOrArea:
                (changed.projectID, changed.project, changed.areaID, changed.area) = (nil, nil, nil, nil)
            case let .area(id):
                (changed.projectID, changed.project, changed.areaID, changed.area) = (nil, nil, id, title)
            case let .project(id, heading):
                (changed.projectID, changed.project, changed.areaID, changed.area) = (id, title, nil, nil)
                changed.headingID = heading
            }
        }
        return changed
    }

    var isUndoable: Bool {
        guard case let .edit(edit) = self else { return true }
        return edit.title != nil || edit.notes != nil || edit.appendNotes != nil || edit.tags != nil || edit.deadline != nil
    }

    func inverse(of original: Todo) -> TodoChange {
        switch self {
        case .complete: .reopen
        case .reopen: original.status == .canceled ? .cancel : .complete
        case .cancel: .reopen
        case .evening: .today
        case .today: .evening
        case let .edit(edit): .edit(edit.inverse(of: original))
        case .move: .move(original.place, title: original.project ?? original.area)
        }
    }

    var event: String {
        switch self {
        case .complete: "todo.completed"
        case .reopen: "todo.reopened"
        case .cancel: "todo.canceled"
        case .evening, .today, .move: "todo.moved"
        case .edit: "todo.edited"
        }
    }

    var doneText: String {
        switch self {
        case .complete: "Completed"
        case .reopen: "Reopened"
        case .cancel: "Canceled"
        case .evening: "Moved to This Evening"
        case .today: "Moved to Today"
        case let .edit(edit): edit.doneText
        case let .move(_, title): "Moved to \(title ?? "No project or area")"
        }
    }

    var failureText: String {
        switch self {
        case .complete: "Couldn't complete it"
        case .reopen: "Couldn't reopen it"
        case .cancel: "Couldn't cancel it"
        case .evening, .today, .move: "Couldn't move it"
        case let .edit(edit): edit.failureText
        }
    }
}
