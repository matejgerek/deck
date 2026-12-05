import Foundation

extension KeyShortcut {
    public var label: String {
        let shortcut = normalized
        return shortcut.modifiers.symbols + shortcut.key.label
    }
}
