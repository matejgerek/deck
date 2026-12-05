import Foundation

extension MeetingsCommandSet {
    func deleteCommands() -> [Command] {
        [
            Command(
                id: CommandID("panel.discard"),
                title: "Delete meeting…",
                shortcut: KeyShortcut(.delete, modifiers: .command),
                layer: .meeting,
                isAvailable: { [weak self] in self?.panel.canDiscard ?? false },
                perform: { [weak self] in self?.panel.requestDelete() }
            ),
            Command(
                id: CommandID("panel.delete.confirm"),
                title: "Delete",
                shortcut: KeyShortcut(.enter),
                layer: .meetingDelete,
                showsInHints: true,
                perform: { [weak self] in self?.panel.confirmDelete() }
            ),
            Command(
                id: CommandID("panel.delete.cancel"),
                title: "Cancel",
                shortcut: KeyShortcut(.escape),
                layer: .meetingDelete,
                showsInHints: true,
                perform: { [weak self] in self?.panel.cancelDelete() }
            ),
        ]
    }
}
