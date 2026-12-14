import DeckCore
import DeckState
import Foundation

public enum TodoContext {
    static let notesLimit = 1_500

    public static func text(for todo: Todo) -> String {
        let todoID = "todo:\(ShortCode.make(.todo, todo.id.rawValue))"
        let split = MeetingReference.split(todo.notes)
        var lines = ["To-do \(todo.title.quoted()) [\(todoID)]"]
        lines += details(todo)
        if let meeting = split.reference {
            let meetingID = "meeting:\(ShortCode.make(.meeting, meeting.id.rawValue))"
            let title = meeting.title.map { "\($0.quoted()) " } ?? ""
            lines.append("From meeting \(title)[\(meetingID)]")
        }
        let notes = split.notes.trimmingCharacters(in: .whitespacesAndNewlines)
        if !notes.isEmpty {
            let shown = notes.count > notesLimit ? String(notes.prefix(notesLimit)) + "… (cut, the rest is in Deck)" : notes
            lines += ["Notes:", shown]
        }
        let readable = split.reference == nil ? "The to-do" : "The to-do and the meeting"
        lines.append("\(readable) can be read through Deck's MCP.")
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
        case .today: "Now"
        case .evening: "Now, this evening"
        case .tomorrow: "Tomorrow"
        case let .date(day): day.description
        case .someday: "Someday"
        case .anytime, nil: nil
        }
    }
}
