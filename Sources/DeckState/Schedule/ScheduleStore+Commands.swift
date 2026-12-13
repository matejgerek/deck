import DeckCore
import Foundation

extension ScheduleStore {
    public func register(in registry: CommandRegistry) {
        let hasSelection: @MainActor () -> Bool = { [weak self] in self?.selection != nil }
        let canEdit: @MainActor () -> Bool = { [weak self] in self?.canEditSelection ?? false }
        registry.register(editorCommands + [
            command("schedule.down", "Next event", .down) { [weak self] in self?.move(by: 1) },
            command("schedule.up", "Previous event", .up) { [weak self] in self?.move(by: -1) },
            command("schedule.up.k", "Previous event", .character("k")) { [weak self] in self?.move(by: -1) },
            command("schedule.edit", "Edit", .character("e"), hints: true, when: canEdit) { [weak self] in self?.beginEdit() },
            command("schedule.join", "Join", .character("o"), hints: true, when: hasSelection) { [weak self] in self?.joinSelected() },
            dayCommand(id: "schedule.day", area: .schedule),
            dayCommand(id: "board.day", area: nil),
            command("schedule.earlier", "Show or hide earlier events", nil, logsRun: true) { [weak self] in
                self?.toggleEarlier()
            },
        ])
    }

    private func dayCommand(id: String, area: FocusArea?) -> Command {
        Command(
            id: CommandID(id),
            title: "Show today or tomorrow in Schedule",
            shortcut: KeyShortcut(.character(".")),
            area: area,
            showsInHints: area != nil,
            liveHintTitle: { [weak self] in self?.showsTomorrow == true ? "Today" : "Tomorrow" },
            logsRun: true,
            perform: { [weak self] in self?.toggleDay() }
        )
    }

    private var editorCommands: [Command] {
        let step = Self.editStep
        return [
            editorCommand("save", "Save", KeyShortcut(.enter), hints: true) { $0.saveEdit() },
            editorCommand("save.command", "Save", KeyShortcut(.enter, modifiers: .command)) { $0.saveEdit() },
            editorCommand("later", "Move 15 min", KeyShortcut(.down, modifiers: .option), hints: true, hintKey: "⌥↑↓") {
                $0.shiftEdit(by: step)
            },
            editorCommand("earlier", "Move 15 min earlier", KeyShortcut(.up, modifiers: .option)) { $0.shiftEdit(by: -step) },
            editorCommand("longer", "Longer", KeyShortcut(.down, modifiers: [.option, .shift])) { $0.resizeEdit(by: step) },
            editorCommand("shorter", "Shorter", KeyShortcut(.up, modifiers: [.option, .shift])) { $0.resizeEdit(by: -step) },
            editorCommand("cancel", "Cancel", KeyShortcut(.escape), hints: true) { $0.cancelEdit() },
        ]
    }

    private func editorCommand(
        _ id: String,
        _ title: String,
        _ shortcut: KeyShortcut,
        hints: Bool = false,
        hintKey: String? = nil,
        _ perform: @escaping @MainActor (ScheduleStore) -> Void
    ) -> Command {
        Command(
            id: CommandID("schedule.editor.\(id)"),
            title: title,
            shortcut: shortcut,
            layer: .eventEditor,
            showsInHints: hints,
            hintKey: hintKey,
            perform: { [weak self] in
                guard let self else { return }
                perform(self)
            }
        )
    }

    private func command(
        _ id: String,
        _ title: String,
        _ key: Key?,
        modifiers: KeyModifiers = [],
        hints: Bool = false,
        logsRun: Bool = false,
        when available: @escaping @MainActor () -> Bool = { true },
        _ perform: @escaping @MainActor () -> Void
    ) -> Command {
        Command(
            id: CommandID(id),
            title: title,
            shortcut: key.map { KeyShortcut($0, modifiers: modifiers) },
            area: .schedule,
            showsInHints: hints,
            logsRun: logsRun,
            isAvailable: available,
            perform: perform
        )
    }
}
