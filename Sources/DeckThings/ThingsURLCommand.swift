import DeckCore
import Foundation

struct ThingsURLCommand: Sendable {
    var command: String
    var parameters: [(String, String)] = []

    var url: URL? {
        let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "-._~"))
        let query = parameters
            .map { name, value in "\(name)=\(value.addingPercentEncoding(withAllowedCharacters: allowed) ?? "")" }
            .joined(separator: "&")
        return URL(string: "things:///\(command)" + (query.isEmpty ? "" : "?\(query)"))
    }

    static func add(_ draft: TodoDraft) -> ThingsURLCommand {
        var parameters = [("title", draft.title), ("when", when(draft.when, reminder: nil))]
        if !draft.notes.isEmpty { parameters.append(("notes", draft.notes)) }
        if !draft.tags.isEmpty { parameters.append(("tags", draft.tags.joined(separator: ","))) }
        if let deadline = draft.deadline { parameters.append(("deadline", deadline.description)) }
        return ThingsURLCommand(command: "add", parameters: parameters)
    }

    static func update(
        _ mutation: TodoMutation,
        of state: ThingsTodoState,
        token: String,
        today: Day,
        tomorrow: Day
    ) -> ThingsURLCommand? {
        var parameters = [("auth-token", token), ("id", state.uuid)]
        switch mutation {
        case .complete: parameters.append(("completed", "true"))
        case .cancel: parameters.append(("canceled", "true"))
        case .reopen: parameters.append((state.status == .canceled ? "canceled" : "completed", "false"))
        case .trash, .move: return nil
        case let .schedule(schedule, reminder):
            parameters.append(("when", when(schedule, reminder: reminder, today: today, tomorrow: tomorrow)))
        case let .edit(edit): parameters += editParameters(edit)
        }
        return ThingsURLCommand(command: state.isProject ? "update-project" : "update", parameters: parameters)
    }

    private static func editParameters(_ edit: TodoEdit) -> [(String, String)] {
        var parameters: [(String, String)] = []
        if let title = edit.title { parameters.append(("title", title)) }
        if let notes = edit.notes { parameters.append(("notes", notes)) }
        if let tags = edit.tags { parameters.append(("tags", tags.joined(separator: ","))) }
        if let items = edit.appendChecklist { parameters.append(("append-checklist-items", items.joined(separator: "\n"))) }
        switch edit.deadline {
        case nil: break
        case .clear: parameters.append(("deadline", ""))
        case let .set(day): parameters.append(("deadline", day.description))
        }
        return parameters
    }

    private static func when(_ schedule: TodoSchedule, reminder: TimeOfDay?, today: Day? = nil, tomorrow: Day? = nil) -> String {
        guard let reminder, schedule != .someday else { return name(schedule) }
        let day: String = switch schedule {
        case .today: today?.description ?? name(schedule)
        case .tomorrow: tomorrow?.description ?? name(schedule)
        default: name(schedule)
        }
        return day + String(format: "@%02d:%02d", reminder.hour, reminder.minute)
    }

    private static func name(_ schedule: TodoSchedule) -> String {
        switch schedule {
        case .today: "today"
        case .evening: "evening"
        case .tomorrow: "tomorrow"
        case let .date(day): day.description
        case .someday: "someday"
        }
    }
}
