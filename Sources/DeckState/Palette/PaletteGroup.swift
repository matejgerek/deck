import Foundation

public enum PaletteGroup: Hashable, Sendable {
    case actions
    case todos
    case meetings

    public var title: String {
        switch self {
        case .actions: "Actions"
        case .todos: "To-dos"
        case .meetings: "Meetings"
        }
    }
}
