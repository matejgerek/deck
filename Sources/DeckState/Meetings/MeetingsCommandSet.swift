import DeckCore
import Foundation
import Observation

@MainActor
public final class MeetingsCommandSet {
    private let registry: CommandRegistry
    private let meetings: MeetingsStore
    private let panel: MeetingPanelStore
    private let recording: RecordingStore
    private let palette: PaletteStore

    public init(
        registry: CommandRegistry,
        meetings: MeetingsStore,
        panel: MeetingPanelStore,
        recording: RecordingStore,
        palette: PaletteStore
    ) {
        self.registry = registry
        self.meetings = meetings
        self.panel = panel
        self.recording = recording
        self.palette = palette
    }

    public func install() {
        registry.register(boardCommands() + columnCommands() + promptCommands() + panelCommands() + paletteCommands())
        observeTitles()
    }

    public func openLatest() {
        if let ready = recording.readyMeeting {
            recording.acknowledge()
            panel.open(ready)
        } else if let latest = meetings.latest {
            panel.open(latest)
        }
    }

    public func activateSelection() {
        switch meetings.selectedRow {
        case let .group(meeting)?: meetings.toggle(meeting)
        case let .suggestion(meeting, _)?, let .recent(meeting)?: panel.open(meeting)
        case nil: return
        }
    }

    private func observeTitles() {
        withObservationTracking {
            _ = meetings.latest?.title
            _ = recording.readyMeeting
            _ = panel.tab
        } onChange: { [weak self] in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.registry.register([self.openLatestCommand(), self.tabCommand()])
                self.observeTitles()
            }
        }
    }

    private func openLatestCommand() -> Command {
        let title = meetings.latest.map { "Open latest meeting · \($0.title)" } ?? "Open latest meeting"
        return Command(
            id: CommandID("meetings.openLatest"),
            title: recording.readyMeeting == nil ? title : "Review the new summary",
            shortcut: KeyShortcut(.character("v")),
            isAvailable: { [weak self] in self?.recording.readyMeeting != nil || self?.meetings.latest != nil },
            perform: { [weak self] in self?.openLatest() }
        )
    }

    private func tabCommand() -> Command {
        Command(
            id: CommandID("panel.tab"),
            title: panel.tab == .summary ? "Show transcript" : "Show summary",
            shortcut: KeyShortcut(.character("t")),
            layer: .meeting,
            showsInHints: true,
            isAvailable: { [weak self] in self?.panel.hasTranscript ?? false },
            perform: { [weak self] in self?.panel.toggleTab() }
        )
    }

    private func boardCommands() -> [Command] {
        [
            Command(
                id: CommandID("recording.start"),
                title: "Start recording",
                shortcut: KeyShortcut(.character("r")),
                showsInHints: true,
                isAvailable: { [weak self] in self?.recording.canRecord ?? false },
                perform: { [weak self] in self?.recording.record() }
            ),
            Command(
                id: CommandID("recording.stop"),
                title: "Stop recording",
                shortcut: KeyShortcut(.character("r")),
                showsInHints: true,
                isAvailable: { [weak self] in self?.recording.isRecording ?? false },
                perform: { [weak self] in self?.recording.stop() }
            ),
            Command(
                id: CommandID("recording.retry"),
                title: "Retry the recording",
                shortcut: KeyShortcut(.character("r"), modifiers: .shift),
                isAvailable: { [weak self] in
                    guard case .failed? = self?.recording.phase else { return false }
                    return true
                },
                perform: { [weak self] in self?.recording.retry() }
            ),
            Command(
                id: CommandID("meetings.retry"),
                title: "Retry the suggested to-do",
                shortcut: KeyShortcut(.character("r"), modifiers: .shift),
                isAvailable: { [weak self] in self?.meetings.failure != nil },
                perform: { [weak self] in self?.meetings.retry() }
            ),
            openLatestCommand(),
            Command(
                id: PaletteStore.openCommand,
                title: "Commands",
                shortcut: KeyShortcut(.character("k"), modifiers: .command),
                showsInHints: true,
                perform: { [weak self] in self?.palette.open() }
            ),
        ]
    }

    private func columnCommands() -> [Command] {
        [
            Command(
                id: CommandID("meetings.up"),
                title: "Move up",
                shortcut: KeyShortcut(.up),
                area: .meetings,
                perform: { [weak self] in self?.meetings.move(by: -1) }
            ),
            Command(
                id: CommandID("meetings.down"),
                title: "Move down",
                shortcut: KeyShortcut(.down),
                area: .meetings,
                perform: { [weak self] in self?.meetings.move(by: 1) }
            ),
            Command(
                id: CommandID("meetings.open"),
                title: "Open meeting",
                shortcut: KeyShortcut(.enter),
                area: .meetings,
                showsInHints: true,
                isAvailable: { [weak self] in self?.meetings.selectedRow != nil },
                perform: { [weak self] in self?.activateSelection() }
            ),
            Command(
                id: CommandID("meetings.toggle"),
                title: "Expand or collapse meeting",
                shortcut: KeyShortcut(.space),
                area: .meetings,
                isAvailable: { [weak self] in
                    guard case .group? = self?.meetings.selectedRow else { return false }
                    return true
                },
                perform: { [weak self] in self?.activateSelection() }
            ),
        ] + suggestionCommands()
    }

    private func suggestionCommands() -> [Command] {
        [
            Command(
                id: CommandID("meetings.add"),
                title: "Add suggested to-do",
                shortcut: KeyShortcut(.character("a")),
                area: .meetings,
                showsInHints: true,
                isAvailable: { [weak self] in self?.meetings.selectedSuggestion != nil },
                perform: { [weak self] in self?.meetings.addSelected() }
            ),
            Command(
                id: CommandID("meetings.skip"),
                title: "Skip suggested to-do",
                shortcut: KeyShortcut(.character("x")),
                area: .meetings,
                showsInHints: true,
                isAvailable: { [weak self] in self?.meetings.selectedSuggestion != nil },
                perform: { [weak self] in self?.meetings.skipSelected() }
            ),
            Command(
                id: CommandID("meetings.addAll"),
                title: "Add all suggested to-dos",
                shortcut: KeyShortcut(.character("a"), modifiers: .shift),
                area: .meetings,
                showsInHints: true,
                isAvailable: { [weak self] in (self?.meetings.selectedGroup?.pending ?? 0) > 0 },
                perform: { [weak self] in self?.meetings.addAllSelected() }
            ),
        ]
    }

    private func promptCommands() -> [Command] {
        [
            Command(
                id: CommandID("recording.prompt.record"),
                title: "Record",
                shortcut: KeyShortcut(.enter),
                layer: .recordingPrompt,
                showsInHints: true,
                perform: { [weak self] in self?.recording.record() }
            ),
            Command(
                id: CommandID("recording.prompt.recordKey"),
                title: "Record",
                shortcut: KeyShortcut(.character("r")),
                layer: .recordingPrompt,
                perform: { [weak self] in self?.recording.record() }
            ),
            Command(
                id: CommandID("recording.prompt.skip"),
                title: "Skip",
                shortcut: KeyShortcut(.escape),
                layer: .recordingPrompt,
                showsInHints: true,
                perform: { [weak self] in self?.recording.skipPrompt() }
            ),
        ]
    }

    private func panelCommands() -> [Command] {
        [
            panelCommand("panel.up", "Previous suggested to-do", KeyShortcut(.up)) { $0.move(by: -1) },
            panelCommand("panel.down", "Select", KeyShortcut(.down), hint: true) { $0.move(by: 1) },
            panelCommand("panel.add", "Add", KeyShortcut(.character("a")), hint: true) { $0.addSelected() },
            panelCommand("panel.addEnter", "Add", KeyShortcut(.enter)) { $0.addSelected() },
            panelCommand("panel.skip", "Skip", KeyShortcut(.character("x")), hint: true) { $0.skipSelected() },
            panelCommand("panel.addAll", "Add all", KeyShortcut(.character("a"), modifiers: .shift), hint: true) { $0.addAll() },
            tabCommand(),
            Command(
                id: CommandID("panel.retry"),
                title: "Retry",
                shortcut: KeyShortcut(.character("r"), modifiers: .shift),
                layer: .meeting,
                showsInHints: true,
                isAvailable: { [weak self] in self?.panel.canRetry ?? false },
                perform: { [weak self] in self?.panel.retry() }
            ),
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
            panelCommand("panel.close", "Close", KeyShortcut(.escape), hint: true) { $0.close() },
        ]
    }

    private func panelCommand(
        _ id: String,
        _ title: String,
        _ shortcut: KeyShortcut,
        hint: Bool = false,
        perform: @escaping @MainActor (MeetingPanelStore) -> Void
    ) -> Command {
        Command(
            id: CommandID(id),
            title: title,
            shortcut: shortcut,
            layer: .meeting,
            showsInHints: hint,
            perform: { [weak self] in
                guard let panel = self?.panel else { return }
                perform(panel)
            }
        )
    }

    private func paletteCommands() -> [Command] {
        [
            paletteCommand("palette.up", "Previous", KeyShortcut(.up)) { $0.move(by: -1) },
            paletteCommand("palette.down", "Select", KeyShortcut(.down), hint: true) { $0.move(by: 1) },
            paletteCommand("palette.run", "Run", KeyShortcut(.enter), hint: true) { $0.run() },
            paletteCommand("palette.close", "Close", KeyShortcut(.escape), hint: true) { $0.close() },
            paletteCommand("palette.toggle", "Close", KeyShortcut(.character("k"), modifiers: .command)) { $0.close() },
        ]
    }

    private func paletteCommand(
        _ id: String,
        _ title: String,
        _ shortcut: KeyShortcut,
        hint: Bool = false,
        perform: @escaping @MainActor (PaletteStore) -> Void
    ) -> Command {
        Command(
            id: CommandID(id),
            title: title,
            shortcut: shortcut,
            layer: .palette,
            showsInHints: hint,
            perform: { [weak self] in
                guard let palette = self?.palette else { return }
                perform(palette)
            }
        )
    }
}
