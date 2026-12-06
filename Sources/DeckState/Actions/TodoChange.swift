import DeckCore
import Foundation

public enum TodoChange: Hashable, Sendable {
    case complete
    case reopen
    case evening
    case today
    case rename(String)
    case notes(String)
    case tags([String])
    case deadline(Day?)
    case appendChecklist([String])

    var mutation: TodoMutation {
        switch self {
        case .complete: .complete
        case .reopen: .reopen
        case .evening: .schedule(.evening)
        case .today: .schedule(.today)
        case let .rename(title): .edit(TodoEdit(title: title))
        case let .notes(notes): .edit(TodoEdit(notes: notes))
        case let .tags(tags): .edit(TodoEdit(tags: tags))
        case let .deadline(day): .edit(TodoEdit(deadline: day.map(DeadlineChange.set) ?? .clear))
        case let .appendChecklist(items): .edit(TodoEdit(appendChecklist: items))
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
        case let .notes(notes): changed.notes = notes
        case let .tags(tags): changed.tags = tags
        case let .deadline(day): changed.deadline = day
        case let .appendChecklist(items):
            changed.checklistItems += items.map { ChecklistItem(title: $0) }
            let progress = changed.checklist ?? ChecklistProgress(done: 0, total: 0)
            changed.checklist = ChecklistProgress(done: progress.done, total: progress.total + items.count)
        }
        return changed
    }

    var isUndoable: Bool {
        if case .appendChecklist = self { return false }
        return true
    }

    func inverse(of original: Todo) -> TodoChange {
        switch self {
        case .complete: .reopen
        case .reopen: .complete
        case .evening: .today
        case .today: .evening
        case .rename: .rename(original.title)
        case .notes: .notes(original.notes)
        case .tags: .tags(original.tags)
        case .deadline: .deadline(original.deadline)
        case .appendChecklist: self
        }
    }

    var doneText: String {
        switch self {
        case .complete: "Completed"
        case .reopen: "Reopened"
        case .evening: "Moved to This Evening"
        case .today: "Moved to Today"
        case .rename: "Renamed"
        case .notes: "Notes saved"
        case .tags: "Tags saved"
        case .deadline(nil): "Deadline cleared"
        case .deadline: "Deadline set"
        case .appendChecklist: "Added to the checklist"
        }
    }

    var failureText: String {
        switch self {
        case .complete: "Couldn't complete it"
        case .reopen: "Couldn't reopen it"
        case .evening, .today: "Couldn't move it"
        case .rename: "Couldn't rename it"
        case .notes: "Couldn't save the notes"
        case .tags: "Couldn't save the tags"
        case .deadline: "Couldn't change the deadline"
        case .appendChecklist: "Couldn't add to the checklist"
        }
    }
}
