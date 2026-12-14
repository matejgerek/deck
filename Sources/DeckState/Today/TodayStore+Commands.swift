import DeckCore
import Foundation

extension TodayStore {
    public func register(in registry: CommandRegistry) {
        registry.register(boardCommands + editorCommands + deferCommands + detailCommands + detailEditorCommands + deadlineCommands)
    }

    private var boardCommands: [Command] {
        let hasSelection: @MainActor () -> Bool = { [weak self] in self?.selection != nil }
        let isOpen: @MainActor () -> Bool = { [weak self] in self?.selectedItem.map { !$0.isDone } ?? false }
        func onSel(_ action: @escaping @MainActor (TodayStore, TodoID) -> Void) -> @MainActor () -> Void {
            { [weak self] in if let self, let id = self.selection { action(self, id) } }
        }
        var nowCmd = Command.key("today.now", "Now", .character("t"), area: .today, hint: true, when: isOpen,
                                 perform: onSel { $0.toggleNow($1) })
        nowCmd.liveHintTitle = { [weak self] in self?.selectedItem?.todo.isInToday == true ? "Out of Now" : "Now" }
        var olderCmd = Command.key(
            "today.older.toggle", "Expand or collapse older to-dos", .enter, area: .today, hint: true,
            when: { [weak self] in self?.isOlderRowSelected ?? false }, perform: { [weak self] in self?.toggleOlder() }
        )
        olderCmd.liveHintTitle = { [weak self] in self?.showsOlder == true ? "Collapse older" : "Expand older" }
        olderCmd.logsRun = true
        var doneCmd = Command.key(
            "today.done.toggle", "Expand or collapse Done", .enter, area: .today, hint: true,
            when: { [weak self] in self?.isDoneRowSelected ?? false }, perform: { [weak self] in self?.toggleDone() }
        )
        doneCmd.liveHintTitle = { [weak self] in self?.showsDone == true ? "Collapse Done" : "Expand Done" }
        doneCmd.logsRun = true
        let complete = onSel { $0.toggleComplete($1) }
        return [
            .key("today.down", "Next to-do", .down, area: .today) { [weak self] in self?.move(by: 1) },
            .key("today.up", "Previous to-do", .up, area: .today) { [weak self] in self?.move(by: -1) },
            .key("today.up.k", "Previous to-do", .character("k"), area: .today) { [weak self] in self?.move(by: -1) },
            .key("today.complete", "Done", .character("."), .command, area: .today, hint: true, when: hasSelection, perform: complete),
            .key("today.complete.x", "Complete or reopen", .character("x"), area: .today, when: hasSelection, perform: complete),
            .key(Self.deferCommand, "Defer", .character("d"), area: .today, hint: true, when: hasSelection) { [weak self] in
                self?.beginDefer()
            },
            .key("today.evening", "This Evening", .character("e"), area: .today, when: hasSelection,
                 perform: onSel { $0.toggleEvening($1) }),
            nowCmd,
            .key("today.someday", "Someday", .character("s"), area: .today, hint: true, when: isOpen,
                 perform: onSel { $0.moveToSomeday($1) }),
            .key("today.cancel", "Cancel to-do", .delete, .command, area: .today, when: isOpen, perform: onSel { $0.cancel($1) }),
            .key("today.copy", "Copy to-do for an agent", .character("c"), .command, area: .today, when: hasSelection,
                 perform: onSel { $0.copyForAgent($1) }),
            olderCmd,
            .key("today.detail", "Open", .enter, area: .today, hint: true, when: hasSelection) { [weak self] in self?.openDetail() },
            doneCmd,
            .key("today.open", "Open in app", .character("o"), area: .today, when: hasSelection, perform: onSel { $0.openInThings($1) }),
            .key("board.new", "New to-do", .character("n"), hint: true) { [weak self] in self?.beginNewTodo() },
        ]
    }

    private var editorCommands: [Command] {
        var save = Command.key(
            "today.editor.save", "Save", .enter, layer: .todoEditor, hint: true,
            when: { [weak self] in if case .notes? = self?.editing { false } else { true } },
            perform: { [weak self] in self?.commitEdit() }
        )
        save.liveHintTitle = { [weak self] in if case .checklistItem? = self?.editing { "Add another" } else { "Save" } }
        var cancel = Command.key("today.editor.cancel", "Done", .escape, layer: .todoEditor, hint: true) { [weak self] in
            self?.cancelEdit()
        }
        cancel.liveHintTitle = { [weak self] in
            switch self?.editing {
            case .newTodo?: "Cancel"
            case .checklistItem?: "Done"
            default: "Save and stop editing"
            }
        }
        return [save, cancel]
    }

    private var deferCommands: [Command] {
        MenuCommands(
            prefix: "today.defer.menu", layer: .deferMenu,
            menu: { [weak self] in self?.deferMenu },
            move: { [weak self] in self?.moveDeferSelection(by: $0) },
            pick: { [weak self] in self?.pickDefer(at: $0) },
            cancel: { [weak self] in self?.cancelDefer() }
        ).commands
    }

    public static let deferCommand: CommandID = "today.defer"
}
