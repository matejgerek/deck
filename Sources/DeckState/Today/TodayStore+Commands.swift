import DeckCore
import Foundation

extension TodayStore {
    public func register(in registry: CommandRegistry) {
        registry.register(boardCommands + editorCommands + deferCommands + detailCommands + detailEditorCommands + deadlineCommands)
    }

    private var boardCommands: [Command] {
        let hasSelection: @MainActor () -> Bool = { [weak self] in self?.selection != nil }
        func onSelection(_ action: @escaping @MainActor (TodayStore, TodoID) -> Void) -> @MainActor () -> Void {
            { [weak self] in
                guard let self, let id = self.selection else { return }
                action(self, id)
            }
        }
        let complete = onSelection { $0.toggleComplete($1) }
        let evening = onSelection { $0.toggleEvening($1) }
        let now = onSelection { $0.toggleNow($1) }
        let someday = onSelection { $0.moveToSomeday($1) }
        let cancel = onSelection { $0.cancel($1) }
        let copy = onSelection { $0.copyForAgent($1) }
        let isOpen: @MainActor () -> Bool = { [weak self] in self?.selectedItem.map { !$0.isDone } ?? false }
        let postpone: @MainActor () -> Void = { [weak self] in self?.beginDefer() }
        let open = onSelection { $0.openInThings($1) }
        return [
            command("today.down", "Next to-do", .down) { [weak self] in self?.move(by: 1) },
            command("today.up", "Previous to-do", .up) { [weak self] in self?.move(by: -1) },
            command("today.up.k", "Previous to-do", .character("k")) { [weak self] in self?.move(by: -1) },
            command("today.complete", "Done", .character("."), modifiers: .command, hints: true, when: hasSelection, complete),
            command("today.complete.x", "Complete or reopen", .character("x"), when: hasSelection, complete),
            command(TodayStore.deferCommand.rawValue, "Defer", .character("d"), hints: true, when: hasSelection, postpone),
            command("today.evening", "This Evening", .character("e"), when: hasSelection, evening),
            Command(
                id: CommandID("today.now"),
                title: "Now",
                shortcut: KeyShortcut(.character("t")),
                area: .today,
                showsInHints: true,
                liveHintTitle: { [weak self] in self?.selectedItem?.todo.isInToday == true ? "Out of Now" : "Now" },
                isAvailable: isOpen,
                perform: now
            ),
            command("today.someday", "Someday", .character("s"), hints: true, when: isOpen, someday),
            command("today.cancel", "Cancel to-do", .delete, modifiers: .command, when: isOpen, cancel),
            command("today.copy", "Copy to-do for an agent", .character("c"), modifiers: .command, when: hasSelection, copy),
            Command(
                id: CommandID("today.older.toggle"),
                title: "Expand or collapse older to-dos",
                shortcut: KeyShortcut(.enter),
                area: .today,
                showsInHints: true,
                liveHintTitle: { [weak self] in self?.showsOlder == true ? "Collapse older" : "Expand older" },
                logsRun: true,
                isAvailable: { [weak self] in self?.isOlderRowSelected ?? false },
                perform: { [weak self] in self?.toggleOlder() }
            ),
            command("today.detail", "Open", .enter, hints: true, when: hasSelection) { [weak self] in self?.openDetail() },
            Command(
                id: CommandID("today.done.toggle"),
                title: "Expand or collapse Done",
                shortcut: KeyShortcut(.enter),
                area: .today,
                showsInHints: true,
                liveHintTitle: { [weak self] in self?.showsDone == true ? "Collapse Done" : "Expand Done" },
                logsRun: true,
                isAvailable: { [weak self] in self?.isDoneRowSelected ?? false },
                perform: { [weak self] in self?.toggleDone() }
            ),
            command("today.open", "Open in app", .character("o"), when: hasSelection, open),
            Command(
                id: CommandID("board.new"),
                title: "New to-do",
                shortcut: KeyShortcut(.character("n")),
                showsInHints: true,
                perform: { [weak self] in self?.beginNewTodo() }
            ),
        ]
    }

    private var editorCommands: [Command] {
        [
            Command(
                id: CommandID("today.editor.save"),
                title: "Save",
                shortcut: KeyShortcut(.enter),
                layer: .todoEditor,
                showsInHints: true,
                liveHintTitle: { [weak self] in
                    if case .checklistItem? = self?.editing { return "Add another" }
                    return "Save"
                },
                isAvailable: { [weak self] in
                    if case .notes? = self?.editing { return false }
                    return true
                },
                perform: { [weak self] in self?.commitEdit() }
            ),
            Command(
                id: CommandID("today.editor.cancel"),
                title: "Done",
                shortcut: KeyShortcut(.escape),
                layer: .todoEditor,
                showsInHints: true,
                liveHintTitle: { [weak self] in
                    switch self?.editing {
                    case .newTodo?: "Cancel"
                    case .checklistItem?: "Done"
                    default: "Save and stop editing"
                    }
                },
                perform: { [weak self] in self?.cancelEdit() }
            ),
        ]
    }

    private var deferCommands: [Command] {
        MenuCommands(
            prefix: "today.defer.menu",
            layer: .deferMenu,
            menu: { [weak self] in self?.deferMenu },
            move: { [weak self] in self?.moveDeferSelection(by: $0) },
            pick: { [weak self] in self?.pickDefer(at: $0) },
            cancel: { [weak self] in self?.cancelDefer() }
        ).commands
    }

    public static let deferCommand = CommandID("today.defer")

    private func command(
        _ id: String,
        _ title: String,
        _ key: Key,
        modifiers: KeyModifiers = [],
        hints: Bool = false,
        when available: @escaping @MainActor () -> Bool = { true },
        _ perform: @escaping @MainActor () -> Void
    ) -> Command {
        Command(
            id: CommandID(id),
            title: title,
            shortcut: KeyShortcut(key, modifiers: modifiers),
            area: .today,
            showsInHints: hints,
            isAvailable: available,
            perform: perform
        )
    }
}
