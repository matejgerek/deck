import Foundation

public struct PaletteItem: Identifiable, Hashable, Sendable {
    public var kind: PaletteItemKind

    public init(_ kind: PaletteItemKind) {
        self.kind = kind
    }

    public var id: String {
        switch kind {
        case .add: "add"
        case let .command(id, _, _): "command:\(id.rawValue)"
        case let .todo(todo): "todo:\(todo.id.rawValue)"
        case let .meeting(hit): "meeting:\(hit.meeting.id.rawValue)"
        }
    }

    public var group: PaletteGroup {
        switch kind {
        case .add, .command: .actions
        case .todo: .todos
        case .meeting: .meetings
        }
    }
}
