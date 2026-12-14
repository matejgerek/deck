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
        if !draft.checklist.isEmpty { parameters.append(("checklist-items", draft.checklist.joined(separator: "\n"))) }
        switch draft.place {
        case nil, .noProjectOrArea: break
        case let .area(area): parameters.append(("list-id", area.rawValue))
        case let .project(project, heading):
            parameters.append(("list-id", project.rawValue))
            if let heading { parameters.append(("heading-id", heading.rawValue)) }
        }
        return ThingsURLCommand(command: "add", parameters: parameters)
    }

    static func addProject(_ draft: ProjectDraft) -> ThingsURLCommand {
        var attributes: [String: Any] = ["title": draft.title]
        if !draft.notes.isEmpty { attributes["notes"] = draft.notes }
        if let when = draft.when { attributes["when"] = name(when) }
        if let deadline = draft.deadline { attributes["deadline"] = deadline.description }
        if let area = draft.area { attributes["area-id"] = area.rawValue }
        guard !draft.headings.isEmpty else {
            let order = ["title", "notes", "when", "deadline", "area-id"]
            let parameters = order.compactMap { key in (attributes[key] as? String).map { (key, $0) } }
            return ThingsURLCommand(command: "add-project", parameters: parameters)
        }
        attributes["items"] = draft.headings.map { ["type": "heading", "attributes": ["title": $0]] }
        let object: [[String: Any]] = [["type": "project", "attributes": attributes]]
        let data = (try? JSONSerialization.data(withJSONObject: object)) ?? Data()
        return ThingsURLCommand(command: "json", parameters: [("data", String(bytes: data, encoding: .utf8) ?? "")])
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
        case .trash: return nil
        case let .move(place):
            guard let move = moveParameters(place, isProject: state.isProject) else { return nil }
            parameters += move
        case let .schedule(schedule, reminder):
            parameters.append(("when", when(schedule, reminder: reminder, today: today, tomorrow: tomorrow)))
        case let .edit(edit): parameters += editParameters(edit)
        }
        return ThingsURLCommand(command: state.isProject ? "update-project" : "update", parameters: parameters)
    }

    private static func moveParameters(_ place: TodoPlace, isProject: Bool) -> [(String, String)]? {
        switch place {
        case .noProjectOrArea: nil
        case let .area(area): [(isProject ? "area-id" : "list-id", area.rawValue)]
        case let .project(project, heading):
            isProject ? nil : [("list-id", project.rawValue)] + (heading.map { [("heading-id", $0.rawValue)] } ?? [])
        }
    }

    private static func editParameters(_ edit: TodoEdit) -> [(String, String)] {
        var parameters: [(String, String)] = []
        if let title = edit.title { parameters.append(("title", title)) }
        if let notes = edit.notes { parameters.append(("notes", notes)) }
        if let more = edit.appendNotes { parameters.append(("append-notes", more)) }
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
        guard let reminder, schedule != .someday, schedule != .anytime else { return name(schedule) }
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
        case .anytime: "anytime"
        case .someday: "someday"
        }
    }
}
