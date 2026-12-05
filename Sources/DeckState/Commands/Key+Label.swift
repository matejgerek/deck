import Foundation

extension Key {
    public var label: String {
        switch self {
        case let .character(character): character.uppercased()
        case .enter: "↵"
        case .escape: "esc"
        case .tab: "tab"
        case .space: "space"
        case .delete: "⌫"
        case .up: "↑"
        case .down: "↓"
        case .left: "←"
        case .right: "→"
        }
    }
}
