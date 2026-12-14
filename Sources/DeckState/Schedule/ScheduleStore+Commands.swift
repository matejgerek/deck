import DeckCore
import Foundation

extension ScheduleStore {
    public func register(in registry: CommandRegistry) {
        let hasSelection: @MainActor () -> Bool = { [weak self] in self?.selection != nil }
        let canEdit: @MainActor () -> Bool = { [weak self] in self?.canEditSelection ?? false }
        var earlier = Command.key("schedule.earlier", "Show or hide earlier events", area: .schedule) { [weak self] in
            self?.toggleEarlier()
        }
        earlier.logsRun = true
        registry.register(editorCommands + [
            .key("schedule.down", "Next event", .down, area: .schedule) { [weak self] in self?.move(by: 1) },
            .key("schedule.up", "Previous event", .up, area: .schedule) { [weak self] in self?.move(by: -1) },
            .key("schedule.up.k", "Previous event", .character("k"), area: .schedule) { [weak self] in self?.move(by: -1) },
            .key("schedule.edit", "Edit", .character("e"), area: .schedule, hint: true, when: canEdit) { [weak self] in self?.beginEdit() },
            .key("schedule.join", "Join", .character("o"), area: .schedule, hint: true, when: hasSelection) { [weak self] in
                self?.joinSelected()
            },
            dayCommand(id: "schedule.day", area: .schedule),
            dayCommand(id: "board.day", area: nil),
            earlier,
        ])
    }

    private func dayCommand(id: CommandID, area: FocusArea?) -> Command {
        var cmd = Command.key(id, "Show today or tomorrow in Schedule", .character("."), area: area, hint: area != nil) { [weak self] in
            self?.toggleDay()
        }
        cmd.liveHintTitle = { [weak self] in self?.showsTomorrow == true ? "Today" : "Tomorrow" }
        cmd.logsRun = true
        return cmd
    }

    private var editorCommands: [Command] {
        let step = Self.editStep
        var later = Command.key("schedule.editor.later", "Move 15 min", .down, .option, layer: .eventEditor, hint: true) { [weak self] in
            self?.shiftEdit(by: step)
        }
        later.hintKey = "⌥↑↓"
        return [
            .key("schedule.editor.save", "Save", .enter, layer: .eventEditor, hint: true) { [weak self] in self?.saveEdit() },
            .key("schedule.editor.save.command", "Save", .enter, .command, layer: .eventEditor) { [weak self] in self?.saveEdit() },
            later,
            .key("schedule.editor.earlier", "Move 15 min earlier", .up, .option, layer: .eventEditor) { [weak self] in
                self?.shiftEdit(by: -step)
            },
            .key("schedule.editor.longer", "Longer", .down, [.option, .shift], layer: .eventEditor) { [weak self] in
                self?.resizeEdit(by: step)
            },
            .key("schedule.editor.shorter", "Shorter", .up, [.option, .shift], layer: .eventEditor) { [weak self] in
                self?.resizeEdit(by: -step)
            },
            .key("schedule.editor.cancel", "Cancel", .escape, layer: .eventEditor, hint: true) { [weak self] in self?.cancelEdit() },
        ]
    }
}
