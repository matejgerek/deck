import DeckCore
import Foundation

enum LibraryText {
    static func event(_ mutation: TodoMutation) -> String {
        switch mutation {
        case .complete: "todo.completed"
        case .reopen: "todo.reopened"
        case .cancel: "todo.canceled"
        case .trash: "todo.trashed"
        case let .schedule(when, _): when == .today || when == .evening ? "todo.moved" : "todo.deferred"
        case .edit: "todo.edited"
        case .move: "todo.moved"
        }
    }

    static func done(_ mutation: TodoMutation, placeTitle: String?) -> String {
        switch mutation {
        case .complete: "Completed"
        case .reopen: "Reopened"
        case .cancel: "Canceled"
        case .trash: "Removed"
        case let .schedule(when, _): "Moved to \(when.label())"
        case let .edit(edit): edit.doneText
        case .move: "Moved to \(placeTitle ?? "No project or area")"
        }
    }

    static func properties(_ mutation: TodoMutation, error: (any Error)?) -> [String: ActivityValue] {
        var properties: [String: ActivityValue] = ["list": "library", "mutation": .string(mutation.activityName)]
        switch mutation {
        case let .schedule(when, _): properties["option"] = .string(when.activityOption)
        case let .edit(edit): properties["field"] = .string(edit.fields.count == 1 ? edit.fields[0] : "multiple")
        case let .move(place): properties["to"] = .string(destination(place))
        case .complete, .reopen, .cancel, .trash: break
        }
        if let error { properties["error"] = .string(ActivityError.code(error)) }
        return properties
    }

    static func event(_ mutation: ProjectMutation) -> String {
        switch mutation {
        case .complete: "todo.completed"
        case .cancel: "todo.canceled"
        case .reopen: "todo.reopened"
        case .schedule: "todo.deferred"
        case .edit: "todo.edited"
        case .move: "todo.moved"
        }
    }

    static func done(_ mutation: ProjectMutation, areaTitle: String?) -> String {
        switch mutation {
        case .complete: "Completed project"
        case .cancel: "Canceled project"
        case .reopen: "Reopened project"
        case let .schedule(when): "Moved project to \(when.label())"
        case let .edit(edit): edit.title != nil && edit.notes == nil && edit.deadline == nil ? "Renamed project" : "Saved project"
        case let .move(area): area == nil ? "Took project out of its area" : "Moved project to \(areaTitle ?? "another area")"
        }
    }

    static func properties(_ mutation: ProjectMutation) -> [String: ActivityValue] {
        var properties: [String: ActivityValue] = ["kind": "project", "list": "library"]
        switch mutation {
        case let .schedule(when): properties["option"] = .string(when.activityOption)
        case let .move(area): properties["to"] = area.map { .string($0.rawValue) } ?? "none"
        case .complete, .cancel, .reopen, .edit: break
        }
        return properties
    }

    private static func destination(_ place: TodoPlace) -> String {
        switch place {
        case .noProjectOrArea: "none"
        case .area: "area"
        case .project: "project"
        }
    }
}
