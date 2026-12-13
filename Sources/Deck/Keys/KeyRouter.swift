import AppKit
import DeckState

@MainActor
struct KeyRouter {
    let registry: CommandRegistry

    func route(_ event: NSEvent, in window: NSWindow) -> Bool {
        guard let shortcut = KeyShortcut(event: event)?.normalized else { return false }
        if let editor = window.firstResponder as? NSTextView, editor.isEditable {
            return routeWhileEditing(shortcut, multiline: !editor.isFieldEditor)
        }
        if registry.handle(shortcut) { return true }
        if !event.isARepeat { registry.refuse(shortcut) }
        return false
    }

    private func routeWhileEditing(_ shortcut: KeyShortcut, multiline: Bool) -> Bool {
        if let action = Self.editAction(shortcut) {
            return NSApp.sendAction(action, to: nil, from: nil)
        }
        let plainKeys: [Key] = multiline ? [.escape] : [.escape, .enter, .up, .down, .tab]
        let reachesCommands = plainKeys.contains(shortcut.key)
            || !shortcut.modifiers.isDisjoint(with: [.command, .control])
        guard reachesCommands else { return false }
        return registry.handle(shortcut)
    }

    private static func editAction(_ shortcut: KeyShortcut) -> Selector? {
        guard case let .character(character) = shortcut.key else { return nil }
        switch (character, shortcut.modifiers) {
        case ("x", .command): return #selector(NSText.cut(_:))
        case ("c", .command): return #selector(NSText.copy(_:))
        case ("v", .command): return #selector(NSText.paste(_:))
        case ("a", .command): return #selector(NSText.selectAll(_:))
        case ("z", .command): return Selector(("undo:"))
        case ("z", [.command, .shift]): return Selector(("redo:"))
        default: return nil
        }
    }
}
