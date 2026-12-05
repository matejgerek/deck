import DeckState
import Foundation

enum ShortcutLabel {
    static func text(_ shortcut: KeyShortcut) -> String {
        var label = ""
        if shortcut.modifiers.contains(.control) { label += "⌃" }
        if shortcut.modifiers.contains(.option) { label += "⌥" }
        if shortcut.modifiers.contains(.shift) { label += "⇧" }
        if shortcut.modifiers.contains(.command) { label += "⌘" }
        return label + key(shortcut.key)
    }

    private static func key(_ key: Key) -> String {
        switch key {
        case let .character(character): String(character).uppercased()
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
