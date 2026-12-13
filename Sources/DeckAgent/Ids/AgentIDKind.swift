import Foundation

enum AgentIDKind: String, CaseIterable, Hashable, Sendable {
    case todo
    case project
    case area
    case heading
    case event
    case meeting
    case suggestion

    var noun: String {
        switch self {
        case .todo: "to-do"
        case .suggestion: "suggested to-do"
        default: rawValue
        }
    }

    var lister: String {
        switch self {
        case .todo: "get_todos or the screen text"
        case .project, .area, .heading: "get_projects"
        case .event: "get_schedule"
        case .meeting: "find_meetings"
        case .suggestion: "get_meeting with parts [\"suggestions\"]"
        }
    }
}
