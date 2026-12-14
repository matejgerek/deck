import DeckCore
import DeckState
import Foundation

public enum TodoContext {
    static let notesLimit = 1_500

    public static func text(for todo: Todo) -> String {
        let todoID = "todo:\(ShortCode.make(.todo, todo.id.rawValue))"
        let split = MeetingReference.split(todo.notes)
        var lines = ["To-do from Things, via Deck: \(todo.title.quoted()) [\(todoID)]"]
        lines += details(todo)
        var reads = ["get_todos {\"ids\": [\"\(todoID)\"]} for full details"]
        if let meeting = split.reference {
            let meetingID = "meeting:\(ShortCode.make(.meeting, meeting.id.rawValue))"
            let title = meeting.title.map { "\($0.quoted()) " } ?? ""
            lines.append("From meeting \(title)[\(meetingID)]")
            reads.append("get_meeting {\"meeting\": \"\(meetingID)\"} for its summary and transcript")
        }
        let notes = split.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        if !notes.isEmpty {
            let shown = notes.count > notesLimit ? String(notes.prefix(notesLimit)) + "… (cut; get_todos has all of it)" : notes
            lines += ["Notes:", shown]
        }
        lines.append("Things link: things:///show?id=\(todo.id.rawValue)")
        lines.append("Deck's MCP tools read more: " + reads.joined(separator: "; ") + ".")
        return lines.joined(separator: "\n")
    }

    private static func details(_ todo: Todo) -> [String] {
        var parts: [String] = []
        if let project = todo.project {
            parts.append("Project: " + (todo.heading.map { "\(project) › \($0)" } ?? project))
        }
        if let area = todo.area { parts.append("Area: \(area)") }
        switch todo.status {
        case .completed: parts.append("Done")
        case .canceled: parts.append("Canceled")
        case .open: if let when = when(todo) { parts.append("When: \(when)") }
        }
        if let deadline = todo.deadline { parts.append("Deadline: \(deadline.description)") }
        if !todo.tags.isEmpty { parts.append("Tags: " + todo.tags.joined(separator: ", ")) }
        if let checklist = todo.checklist { parts.append("Checklist: \(checklist.done) of \(checklist.total) done") }
        guard !parts.isEmpty else { return [] }
        return [parts.joined(separator: " · ")]
    }

    private static func when(_ todo: Todo) -> String? {
        switch todo.when {
        case .today: "Now (Things Today)"
        case .evening: "Now, this evening"
        case .tomorrow: "Tomorrow"
        case let .date(day): day.description
        case .someday: "Someday"
        case .anytime, nil: nil
        }
    }
}
