import Foundation
import Observation

@MainActor
@Observable
public final class CommandRegistry {
    public private(set) var all: [Command] = []
    private let focus: FocusModel

    public init(focus: FocusModel) {
        self.focus = focus
    }

    public func register(_ commands: [Command]) {
        let ids = Set(commands.map(\.id))
        all.removeAll { ids.contains($0.id) }
        all.append(contentsOf: commands)
    }

    public func register(_ commands: [Command], after anchor: CommandID) {
        let ids = Set(commands.map(\.id))
        all.removeAll { ids.contains($0.id) }
        guard let index = all.firstIndex(where: { $0.id == anchor }) else {
            all.append(contentsOf: commands)
            return
        }
        all.insert(contentsOf: commands, at: index + 1)
    }

    public func unregister(_ ids: [CommandID]) {
        let removed = Set(ids)
        all.removeAll { removed.contains($0.id) }
    }

    public var available: [Command] {
        all.filter(isActive)
    }

    public var hints: [Command] {
        let active = available
        var winners: [KeyShortcut: Command] = [:]
        for command in active {
            guard let shortcut = command.shortcut?.normalized else { continue }
            if winners[shortcut] == nil || (winners[shortcut]?.area == nil && command.area != nil) {
                winners[shortcut] = command
            }
        }
        return active.filter { command in
            guard command.showsInHints, let shortcut = command.shortcut?.normalized else { return false }
            return winners[shortcut]?.id == command.id
        }
    }

    public func command(_ id: CommandID) -> Command? {
        all.first { $0.id == id }
    }

    @discardableResult
    public func perform(_ id: CommandID) -> Bool {
        guard let command = command(id), command.isAvailable() else { return false }
        command.perform()
        return true
    }

    @discardableResult
    public func handle(_ shortcut: KeyShortcut) -> Bool {
        guard let command = resolve(shortcut, among: available) else { return false }
        command.perform()
        return true
    }

    private func resolve(_ shortcut: KeyShortcut, among commands: [Command]) -> Command? {
        let wanted = shortcut.normalized
        let matches = commands.filter { $0.shortcut?.normalized == wanted }
        return matches.first { $0.area == focus.area } ?? matches.first { $0.area == nil }
    }

    private func isActive(_ command: Command) -> Bool {
        command.layer == focus.layer && (command.area == nil || command.area == focus.area) && command.isAvailable()
    }
}
