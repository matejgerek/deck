import Foundation

extension MeetingsCommandSet {
    func transcriptCommands() -> [Command] {
        findCommands() + renameCommands() + speakerCommands()
    }

    private func findCommands() -> [Command] {
        [
            transcriptCommand(
                "panel.find", "Find", KeyShortcut(.character("f"), modifiers: .command), layer: .meeting, hint: true,
                isAvailable: { $0.canFind }, perform: { $0.openFind() }
            ),
            transcriptCommand(
                "panel.findSlash", "Find in transcript", KeyShortcut(.character("/")), layer: .meeting,
                isAvailable: { $0.canFind }, perform: { $0.openFind() }
            ),
            transcriptCommand("find.next", "Next", KeyShortcut(.enter), layer: .transcriptFind, hint: true) { $0.nextMatch() },
            transcriptCommand("find.previous", "Previous", KeyShortcut(.enter, modifiers: .shift), layer: .transcriptFind, hint: true) {
                $0.previousMatch()
            },
            transcriptCommand("find.down", "Next", KeyShortcut(.down), layer: .transcriptFind) { $0.nextMatch() },
            transcriptCommand("find.up", "Previous", KeyShortcut(.up), layer: .transcriptFind) { $0.previousMatch() },
            transcriptCommand("find.close", "Close", KeyShortcut(.escape), layer: .transcriptFind, hint: true) { $0.closeFind() },
            transcriptCommand("find.again", "Find", KeyShortcut(.character("f"), modifiers: .command), layer: .transcriptFind) {
                $0.nextMatch()
            },
        ]
    }

    private func renameCommands() -> [Command] {
        [
            transcriptCommand(
                "panel.renameSpeaker", "Rename speaker", KeyShortcut(.character("n")), layer: .meeting,
                isAvailable: { $0.tab == .transcript && $0.hasTranscript }, perform: { $0.startRenameFocused() }
            ),
            transcriptCommand("rename.up", "Previous", KeyShortcut(.up), layer: .speakerRename) { $0.moveRenameChoice(by: -1) },
            transcriptCommand("rename.down", "Choose", KeyShortcut(.down), layer: .speakerRename, hint: true) {
                $0.moveRenameChoice(by: 1)
            },
            transcriptCommand("rename.commit", "Rename", KeyShortcut(.enter), layer: .speakerRename, hint: true) { $0.commitRename() },
            transcriptCommand("rename.cancel", "Cancel", KeyShortcut(.escape), layer: .speakerRename, hint: true) { $0.cancelRename() },
        ]
    }

    private func speakerCommands() -> [Command] {
        (1...9).map { number in
            transcriptCommand(
                "panel.speaker\(number)",
                "Show only speaker \(number)",
                KeyShortcut(.character(Character(String(number)))),
                layer: .meeting,
                logsRun: true,
                isAvailable: { $0.tab == .transcript && $0.speakerShares.count >= number },
                perform: { $0.toggleSpeaker(at: number - 1) }
            )
        }
    }

    private func transcriptCommand(
        _ id: String,
        _ title: String,
        _ shortcut: KeyShortcut,
        layer: FocusLayer,
        hint: Bool = false,
        logsRun: Bool = false,
        isAvailable: @escaping @MainActor (MeetingPanelStore) -> Bool = { _ in true },
        perform: @escaping @MainActor (MeetingPanelStore) -> Void
    ) -> Command {
        Command(
            id: CommandID(id),
            title: title,
            shortcut: shortcut,
            layer: layer,
            showsInHints: hint,
            logsRun: logsRun,
            isAvailable: { [weak self] in self.map { isAvailable($0.panel) } ?? false },
            perform: { [weak self] in
                guard let panel = self?.panel else { return }
                perform(panel)
            }
        )
    }
}
