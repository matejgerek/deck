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

    public func unregister(_ ids: [CommandID]) {
        let removed = Set(ids)
        all.removeAll { removed.contains($0.id) }
    }

    public var available: [Command] {
        all.filter(isActive)
    }

    public var hints: [Command] {
        available.filter { $0.showsInHints && $0.shortcut != nil }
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
        let matches = available.filter { $0.shortcut == shortcut }
        guard let command = matches.first(where: { $0.area == focus.area }) ?? matches.first(where: { $0.area == nil }) else {
            return false
        }
        command.perform()
        return true
    }

    private func isActive(_ command: Command) -> Bool {
        command.layer == focus.layer && (command.area == nil || command.area == focus.area) && command.isAvailable()
    }
}
