import DeckCore
import Foundation

extension TodoEdit {
    var fields: [String] {
        [
            title.map { _ in "title" },
            notes == nil && appendNotes == nil ? nil : "notes",
            tags.map { _ in "tags" },
            deadline.map { _ in "deadline" },
            appendChecklist.map { _ in "checklist" },
        ].compactMap(\.self)
    }

    var isEmpty: Bool { fields.isEmpty }

    func applied(to todo: Todo) -> Todo {
        var changed = todo
        if let title { changed.title = title }
        if let notes { changed.notes = notes }
        if let appendNotes {
            changed.notes = changed.notes.isEmpty ? appendNotes : changed.notes + "\n" + appendNotes
        }
        if let tags { changed.tags = tags }
        switch deadline {
        case let .set(day)?: changed.deadline = day
        case .clear?: changed.deadline = nil
        case nil: break
        }
        if let items = appendChecklist, !items.isEmpty {
            changed.checklistItems += items.map { ChecklistItem(title: $0) }
            let progress = changed.checklist ?? ChecklistProgress(done: 0, total: 0)
            changed.checklist = ChecklistProgress(done: progress.done, total: progress.total + items.count)
        }
        return changed
    }

    func inverse(of original: Todo) -> TodoEdit {
        TodoEdit(
            title: title.map { _ in original.title },
            notes: notes == nil && appendNotes == nil ? nil : original.notes,
            tags: tags.map { _ in original.tags },
            deadline: deadline.map { _ in original.deadline.map(DeadlineChange.set) ?? .clear }
        )
    }

    var doneText: String {
        guard fields.count == 1 else { return "Saved" }
        if title != nil { return "Renamed" }
        if notes != nil { return "Notes saved" }
        if appendNotes != nil { return "Added to the notes" }
        if tags != nil { return "Tags saved" }
        if case .clear? = deadline { return "Deadline cleared" }
        if deadline != nil { return "Deadline set" }
        return "Added to the checklist"
    }

    var failureText: String {
        guard fields.count == 1 else { return "Couldn't save the changes" }
        if title != nil { return "Couldn't rename it" }
        if notes != nil || appendNotes != nil { return "Couldn't save the notes" }
        if tags != nil { return "Couldn't save the tags" }
        if deadline != nil { return "Couldn't change the deadline" }
        return "Couldn't add to the checklist"
    }
}
