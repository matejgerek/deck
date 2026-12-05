import DeckCore
import Foundation

public enum TodoChange: Hashable, Sendable {
    case complete
    case reopen
    case evening
    case today
    case rename(String)

    var mutation: TodoMutation {
        switch self {
        case .complete: .complete
        case .reopen: .reopen
        case .evening: .schedule(.evening)
        case .today: .schedule(.today)
        case let .rename(title): .edit(TodoEdit(title: title))
        }
    }

    func applied(to todo: Todo) -> Todo {
        var changed = todo
        switch self {
        case .complete: changed.status = .completed
        case .reopen: changed.status = .open
        case .evening: changed.isEvening = true
        case .today: changed.isEvening = false
        case let .rename(title): changed.title = title
        }
        return changed
    }

    func inverse(of original: Todo) -> TodoChange {
        switch self {
        case .complete: .reopen
        case .reopen: .complete
        case .evening: .today
        case .today: .evening
        case .rename: .rename(original.title)
        }
    }

    var doneText: String {
        switch self {
        case .complete: "Completed in Things"
        case .reopen: "Reopened in Things"
        case .evening: "Moved to This Evening in Things"
        case .today: "Moved to Today in Things"
        case .rename: "Renamed in Things"
        }
    }

    var failureText: String {
        switch self {
        case .complete: "Couldn't complete it in Things"
        case .reopen: "Couldn't reopen it in Things"
        case .evening, .today: "Couldn't move it in Things"
        case .rename: "Couldn't rename it in Things"
        }
    }
}
