import DeckCore
import Foundation

extension TodayStore {
    var detailCommands: [Command] {
        var down = detailCommand("down", "Field", KeyShortcut(.down), hints: true) { $0.moveField(by: 1) }
        down.hintKey = "↑↓"
        var edit = detailCommand("edit", "Edit", KeyShortcut(.enter), hints: true) { $0.activateField() }
        edit.liveHintTitle = { [weak self] in self?.detail?.field.verb ?? "Edit" }
        var next = detailCommand("next", "Next to-do", KeyShortcut(.down, modifiers: .command), hints: true) { $0.stepDetail(by: 1) }
        next.hintKey = "⌘↑↓"
        let onChecklist: @MainActor () -> Bool = { [weak self] in self?.detail?.field == .checklist }
        let canUndo: @MainActor () -> Bool = { [weak self] in self?.actions.canUndo ?? false }
        return [
            down,
            detailCommand("up", "Previous field", KeyShortcut(.up)) { $0.moveField(by: -1) },
            detailCommand("down.j", "Field", KeyShortcut(.character("j"))) { $0.moveField(by: 1) },
            detailCommand("up.k", "Previous field", KeyShortcut(.character("k"))) { $0.moveField(by: -1) },
            edit,
            next,
            detailCommand("previous", "Previous to-do", KeyShortcut(.up, modifiers: .command)) { $0.stepDetail(by: -1) },
            detailCommand("complete", "Done", KeyShortcut(.character("."), modifiers: .command), hints: true) {
                $0.completeFromDetail()
            },
            detailCommand("defer", "Defer", KeyShortcut(.character("d")), hints: true) { $0.beginDefer() },
            detailCommand("evening", "This Evening", KeyShortcut(.character("e"))) { store in
                if let id = store.detail?.todo { store.toggleEvening(id) }
            },
            detailCommand("open", "Open in app", KeyShortcut(.character("o")), hints: true) { store in
                if let id = store.detail?.todo { store.openInThings(id) }
            },
            detailCommand("tick", "Tick", KeyShortcut(.space), when: onChecklist) { $0.explainChecklistTick() },
            detailCommand("close", "Close", KeyShortcut(.escape), hints: true) { $0.closeDetail() },
            detailCommand("undo", "Undo", KeyShortcut(.character("z"), modifiers: .command), when: canUndo) { $0.actions.undo() },
        ]
    }

    var detailEditorCommands: [Command] {
        let editingExisting: @MainActor () -> Bool = { [weak self] in
            guard let editing = self?.editing else { return false }
            return editing != .newTodo
        }
        let editingNotes: @MainActor () -> Bool = { [weak self] in
            if case .notes? = self?.editing { return true }
            return false
        }
        return [
            Command(
                id: CommandID("today.editor.saveNotes"),
                title: "Save",
                shortcut: KeyShortcut(.enter, modifiers: .command),
                layer: .todoEditor,
                showsInHints: true,
                isAvailable: editingNotes,
                perform: { [weak self] in self?.finishEdit() }
            ),
            Command(
                id: CommandID("today.editor.complete"),
                title: "Save and complete",
                shortcut: KeyShortcut(.character("."), modifiers: .command),
                layer: .todoEditor,
                showsInHints: true,
                isAvailable: editingExisting,
                perform: { [weak self] in self?.completeFromDetail() }
            ),
            Command(
                id: CommandID("today.editor.theirs"),
                title: "Use the other version",
                shortcut: KeyShortcut(.enter, modifiers: [.command, .shift]),
                layer: .todoEditor,
                isAvailable: { [weak self] in self?.notesChangedElsewhere ?? false },
                perform: { [weak self] in self?.useTheirNotes() }
            ),
        ]
    }

    var deadlineCommands: [Command] {
        MenuCommands(
            prefix: "today.deadline.menu",
            layer: .deadlineMenu,
            count: { [weak self] in self?.deadlineMenu?.options.count ?? 0 },
            move: { [weak self] in self?.moveDeadlineSelection(by: $0) },
            pick: { [weak self] in self?.pickDeadline(at: $0) },
            confirm: { [weak self] in self?.confirmDeadline() },
            cancel: { [weak self] in self?.cancelDeadline() }
        ).commands + [
            Command(
                id: CommandID("today.deadline.menu.clear"),
                title: "Clear",
                shortcut: KeyShortcut(.delete),
                layer: .deadlineMenu,
                showsInHints: true,
                perform: { [weak self] in self?.clearDeadline() }
            ),
        ]
    }

    private func detailCommand(
        _ id: String,
        _ title: String,
        _ shortcut: KeyShortcut,
        hints: Bool = false,
        when available: @escaping @MainActor () -> Bool = { true },
        _ perform: @escaping @MainActor (TodayStore) -> Void
    ) -> Command {
        Command(
            id: CommandID("today.detail.\(id)"),
            title: title,
            shortcut: shortcut,
            layer: .todoDetail,
            showsInHints: hints,
            isAvailable: { [weak self] in self?.detail != nil && available() },
            perform: { [weak self] in
                guard let self else { return }
                perform(self)
            }
        )
    }
}
