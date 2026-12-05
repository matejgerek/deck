import DeckCore
import Foundation

extension ScheduleStore {
    public func register(in registry: CommandRegistry) {
        let hasSelection: @MainActor () -> Bool = { [weak self] in self?.selection != nil }
        registry.register([
            command("schedule.down", "Next event", .down) { [weak self] in self?.move(by: 1) },
            command("schedule.down.j", "Next event", .character("j")) { [weak self] in self?.move(by: 1) },
            command("schedule.up", "Previous event", .up) { [weak self] in self?.move(by: -1) },
            command("schedule.up.k", "Previous event", .character("k")) { [weak self] in self?.move(by: -1) },
            command("schedule.join", "Join", .character("o"), hints: true, when: hasSelection) { [weak self] in self?.joinSelected() },
            command("schedule.earlier", "Show or hide earlier events", nil) { [weak self] in
                self?.toggleEarlier()
            },
            command("schedule.next", "From meetings", .tab, hints: true) { [weak self] in self?.focus.area = .meetings },
            command("schedule.previous", "Today", .tab, modifiers: .shift) { [weak self] in self?.focus.area = .today },
            command("schedule.left", "Today", .left) { [weak self] in self?.focus.area = .today },
        ])
    }

    private func command(
        _ id: String,
        _ title: String,
        _ key: Key?,
        modifiers: KeyModifiers = [],
        hints: Bool = false,
        when available: @escaping @MainActor () -> Bool = { true },
        _ perform: @escaping @MainActor () -> Void
    ) -> Command {
        Command(
            id: CommandID(id),
            title: title,
            shortcut: key.map { KeyShortcut($0, modifiers: modifiers) },
            area: .schedule,
            showsInHints: hints,
            isAvailable: available,
            perform: perform
        )
    }
}
