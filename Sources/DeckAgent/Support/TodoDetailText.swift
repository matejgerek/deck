import DeckCore
import DeckState
import Foundation

@MainActor
struct TodoDetailText {
    let ids: AgentIDs
    let clock: AgentClock

    private static let notesLimit = 1_500

    func text(_ todo: Todo) -> String {
        let split = MeetingReference.split(todo.notes)
        var lines = ["[\(ids.todo(todo.id))] \(todo.title) · \(status(todo)) · \(when(todo))"]
        if let projectID = todo.projectID {
            var place = "Project: \(todo.project ?? "?") [\(ids.project(projectID))]"
            if let headingID = todo.headingID { place += " › \(todo.heading ?? "?") [\(ids.heading(headingID))]" }
            lines.append(place)
        } else if let areaID = todo.areaID {
            lines.append("Area: \(todo.area ?? "?") [\(ids.area(areaID))]")
        } else {
            lines.append("No project or area")
        }
        if let deadline = todo.deadline { lines.append("Deadline: \(clock.relative(deadline))") }
        if !todo.tags.isEmpty { lines.append("Tags: \(todo.tags.joined(separator: ", "))") }
        if let reminder = todo.reminder { lines.append("Reminder: \(clock.dateTime(reminder))") }
        if todo.repeats { lines.append("Repeats") }
        if !todo.checklistItems.isEmpty {
            let done = todo.checklistItems.filter(\.isDone).count
            let items = todo.checklistItems.map { ($0.isDone ? "✓ " : "○ ") + $0.title }
            lines.append("Checklist \(done)/\(todo.checklistItems.count): " + items.joined(separator: "; "))
        }
        if let reference = split.reference {
            lines.append("From meeting: \(reference.title ?? "a meeting") [\(ids.meeting(reference.id))]")
        }
        let notes = split.notes.trimmed
        lines.append(notes.isEmpty ? "No notes" : "Notes: " + notes.clipped(Self.notesLimit))
        return lines.joined(separator: "\n")
    }

    private func status(_ todo: Todo) -> String {
        switch todo.status {
        case .open: "open"
        case .completed: "done"
        case .canceled: "canceled"
        }
    }

    private func when(_ todo: Todo) -> String {
        if todo.isEvening { return "This Evening" }
        return todo.when.map(clock.schedule) ?? "Anytime"
    }
}
