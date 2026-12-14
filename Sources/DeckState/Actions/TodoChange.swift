import DeckCore
import Foundation

public enum TodoChange: Hashable, Sendable {
    case complete
    case reopen
    case cancel
    case evening
    case today
    case intoNow
    case outOfNow
    case edit(TodoEdit)
    case move(TodoPlace, title: String?)

    var mutation: TodoMutation {
        switch self {
        case .complete: .complete
        case .reopen: .reopen
        case .cancel: .cancel
        case .evening: .schedule(.evening)
        case .today: .schedule(.today)
        case .intoNow: .schedule(.today)
        case .outOfNow: .schedule(.anytime)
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
        case .evening:
            changed.isEvening = true
            changed.when = .evening
        case .today, .intoNow:
            changed.isEvening = false
            changed.when = .today
        case .outOfNow:
            changed.isEvening = false
            changed.when = nil
            changed.scheduledDay = nil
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
        case .evening: original.isInToday ? .today : .outOfNow
        case .today: .evening
        case .intoNow: .outOfNow
        case .outOfNow: original.isEvening ? .evening : .intoNow
        case let .edit(edit): .edit(edit.inverse(of: original))
        case .move: .move(original.place, title: original.project ?? original.area)
        }
    }

    var event: String {
        switch self {
        case .complete: "todo.completed"
        case .reopen: "todo.reopened"
        case .cancel: "todo.canceled"
        case .evening, .today, .intoNow, .outOfNow, .move: "todo.moved"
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
        case .intoNow: "Moved to Now"
        case .outOfNow: "Moved out of Now"
        case let .edit(edit): edit.doneText
        case let .move(_, title): "Moved to \(title ?? "No project or area")"
        }
    }

    var failureText: String {
        switch self {
        case .complete: "Couldn't complete it"
        case .reopen: "Couldn't reopen it"
        case .cancel: "Couldn't cancel it"
        case .evening, .today, .intoNow, .outOfNow, .move: "Couldn't move it"
        case let .edit(edit): edit.failureText
        }
    }
}
