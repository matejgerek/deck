import DeckState
import Foundation

@MainActor
enum SnapshotKeys {
    static func play(_ script: String, registry: CommandRegistry, focus: FocusModel, today: TodayStore) async {
        for step in script.split(separator: ",").map(String.init) {
            if step == "reopen" {
                focus.dismiss()
                focus.summon()
            } else if step.hasPrefix("type:") {
                today.editText = String(step.dropFirst("type:".count)).replacingOccurrences(of: "\\n", with: "\n")
            } else if let shortcut = shortcut(step) {
                registry.handle(shortcut)
            }
            try? await Task.sleep(for: .milliseconds(150))
        }
        try? await Task.sleep(for: .milliseconds(600))
    }

    private static func shortcut(_ step: String) -> KeyShortcut? {
        var modifiers: KeyModifiers = []
        var name = step
        for (prefix, modifier) in [("cmd+", KeyModifiers.command), ("shift+", .shift)] where name.hasPrefix(prefix) {
            modifiers.insert(modifier)
            name.removeFirst(prefix.count)
        }
        let key: Key? = switch name {
        case "down": .down
        case "up": .up
        case "enter": .enter
        case "esc": .escape
        case "space": .space
        case "delete": .delete
        case "tab": .tab
        case "left": .left
        case "right": .right
        default: name.count == 1 ? name.first.map(Key.character) : nil
        }
        return key.map { KeyShortcut($0, modifiers: modifiers) }
    }
}
