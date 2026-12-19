import DeckCore
import Foundation

@MainActor
public final class MeetingsCommandSet {
    private let registry: CommandRegistry
    private let meetings: MeetingsStore
    let panel: MeetingPanelStore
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
        registry.register(
            boardCommands() + columnCommands() + promptCommands() + panelCommands() + deleteCommands() + transcriptCommands()
                + paletteCommands()
        )
    }

    public func openLatest() {
        if let ready = recording.readyMeeting {
            recording.acknowledge()
            panel.open(ready, via: .latest)
        } else if let latest = meetings.latest {
            panel.open(latest, via: .latest)
        }
    }

    public func activateSelection() {
        switch meetings.selectedRow {
        case let .group(meeting)?: meetings.toggle(meeting)
        case let .suggestion(meeting, _)?, let .recent(meeting)?: panel.open(meeting, via: .column)
        case nil: return
        }
    }

    private func openLatestCommand() -> Command {
        let meetings = meetings, recording = recording
        return .key(
            "meetings.openLatest", Self.openLatestTitle(meetings: meetings, recording: recording), .character("v"),
            when: { [weak self] in self?.recording.readyMeeting != nil || self?.meetings.latest != nil },
            perform: { [weak self] in self?.openLatest() }
        )
    }

    private static func openLatestTitle(meetings: MeetingsStore, recording: RecordingStore) -> String {
        guard recording.readyMeeting == nil else { return "Review the new summary" }
        return meetings.latest.map { "Open latest meeting · \($0.title)" } ?? "Open latest meeting"
    }

    private func tabCommand() -> Command {
        let panel = panel
        return .key(
            "panel.tab", panel.tab == .summary ? "Show transcript" : "Show summary", .character("t"),
            layer: .meeting, hint: true, when: { [weak self] in self?.panel.hasTranscript ?? false },
            perform: { [weak self] in self?.panel.toggleTab() }
        )
    }

    private func boardCommands() -> [Command] {
        [
            .key("recording.start", "Start recording", .character("r"), hint: true,
                 when: { [weak self] in self?.recording.canRecord ?? false }, perform: { [weak self] in self?.recording.record() }),
            .key("recording.stop", "Stop recording", .character("r"), hint: true,
                 when: { [weak self] in self?.recording.isRecording ?? false }, perform: { [weak self] in self?.recording.stop() }),
            .key("recording.retry", "Retry the recording", .character("r"), .shift,
                 when: { [weak self] in if case .failed? = self?.recording.phase { true } else { false } },
                 perform: { [weak self] in self?.recording.retry() }),
            .key("meetings.retryAnywhere", "Retry the suggested to-do", .character("r"), .shift,
                 when: { [weak self] in self.map { $0.meetings.failure != nil && !$0.meetings.isFocused } ?? false },
                 perform: { [weak self] in self?.meetings.retry() }),
            openLatestCommand(),
            .key(PaletteStore.openCommand, "Commands", .character("k"), .command, hint: true) { [weak self] in self?.palette.open() },
        ]
    }

    private func columnCommands() -> [Command] {
        var toggle = Command.key(
            "meetings.toggle", "Expand or collapse meeting", .space, area: .meetings,
            when: { [weak self] in if case .group? = self?.meetings.selectedRow { true } else { false } },
            perform: { [weak self] in self?.activateSelection() }
        )
        toggle.logsRun = true
        let hasSug: @MainActor () -> Bool = { [weak self] in self?.meetings.selectedSuggestion != nil }
        return [
            .key("meetings.retry", "Retry the suggested to-do", .character("r"), .shift, area: .meetings,
                 when: { [weak self] in self?.meetings.failure != nil }, perform: { [weak self] in self?.meetings.retry() }),
            .key("meetings.up", "Move up", .up, area: .meetings) { [weak self] in self?.meetings.move(by: -1) },
            .key("meetings.down", "Move down", .down, area: .meetings) { [weak self] in self?.meetings.move(by: 1) },
            .key("meetings.open", "Open meeting", .enter, area: .meetings, hint: true,
                 when: { [weak self] in self?.meetings.selectedRow != nil }, perform: { [weak self] in self?.activateSelection() }),
            toggle,
            .key("meetings.add", "Add suggested to-do", .character("a"), area: .meetings, hint: true, when: hasSug) { [weak self] in
                self?.meetings.addSelected()
            },
            .key("meetings.skip", "Skip suggested to-do", .character("x"), area: .meetings, hint: true, when: hasSug) { [weak self] in
                self?.meetings.skipSelected()
            },
            .key("meetings.addAll", "Add all suggested to-dos", .character("a"), .shift, area: .meetings, hint: true,
                 when: { [weak self] in (self?.meetings.selectedGroup?.pending ?? 0) > 0 },
                 perform: { [weak self] in self?.meetings.addAllSelected() }),
        ]
    }

    private func promptCommands() -> [Command] {
        [
            .key("recording.prompt.record", "Record", .character("r"), layer: .recordingPrompt, hint: true) { [weak self] in
                self?.recording.record()
            },
            .key("recording.prompt.skip", "Skip", .escape, layer: .recordingPrompt, hint: true) { [weak self] in
                self?.recording.skipPrompt()
            },
        ]
    }

    private func panelCommands() -> [Command] {
        let hasAny: @MainActor (MeetingPanelStore) -> Bool = { !$0.suggestions.isEmpty }
        let hasPending: @MainActor (MeetingPanelStore) -> Bool = { $0.selectedPendingSuggestion != nil }
        let hasPendingLeft: @MainActor (MeetingPanelStore) -> Bool = { $0.pendingCount > 0 }
        return [
            panelCommand("panel.up", "Previous suggested to-do", .up, when: hasAny) { $0.move(by: -1) },
            panelCommand("panel.down", "Select", .down, hint: true, when: hasAny) { $0.move(by: 1) },
            panelCommand("panel.add", "Add", .character("a"), hint: true, when: hasPending) { $0.addSelected() },
            panelCommand("panel.addEnter", "Add", .enter, when: hasPending) { $0.addSelected() },
            panelCommand("panel.skip", "Skip", .character("x"), hint: true, when: hasPending) { $0.skipSelected() },
            panelCommand("panel.addAll", "Add all", .character("a"), .shift, hint: true, when: hasPendingLeft) { $0.addAll() },
            tabCommand(),
            .key("panel.copyTranscript", "Copy transcript", .character("c"), [.command, .shift], layer: .meeting,
                 when: { [weak self] in self?.panel.hasTranscript ?? false }, perform: { [weak self] in self?.panel.copyTranscript() }),
            .key("panel.copySummary", "Copy summary as Markdown", .character("c"), [.command, .option], layer: .meeting,
                 when: { [weak self] in self?.panel.hasSummary ?? false }, perform: { [weak self] in self?.panel.copySummary() }),
            .key("panel.retry", "Retry", .character("r"), .shift, layer: .meeting, hint: true,
                 when: { [weak self] in self?.panel.canRetry ?? false }, perform: { [weak self] in self?.panel.retry() }),
            panelCommand("panel.close", "Close", .escape, hint: true) { $0.backOutOrClose() },
        ]
    }

    private func panelCommand(
        _ id: CommandID,
        _ title: String,
        _ key: Key,
        _ modifiers: KeyModifiers = [],
        hint: Bool = false,
        when available: @escaping @MainActor (MeetingPanelStore) -> Bool = { _ in true },
        perform: @escaping @MainActor (MeetingPanelStore) -> Void
    ) -> Command {
        .key(
            id, title, key, modifiers, layer: .meeting, hint: hint,
            when: { [weak self] in self.map { available($0.panel) } ?? false },
            perform: { [weak self] in
                if let panel = self?.panel { perform(panel) }
            }
        )
    }

    private func paletteCommands() -> [Command] {
        [
            paletteCommand("palette.up", "Previous", .up) { $0.move(by: -1) },
            paletteCommand("palette.down", "Select", .down, hint: true) { $0.move(by: 1) },
            paletteCommand("palette.run", "Run", .enter, hint: true) { $0.run() },
            paletteCommand("palette.close", "Close", .escape, hint: true) { $0.close() },
            paletteCommand("palette.toggle", "Close", .character("k"), .command) { $0.close() },
        ]
    }

    private func paletteCommand(
        _ id: CommandID,
        _ title: String,
        _ key: Key,
        _ modifiers: KeyModifiers = [],
        hint: Bool = false,
        perform: @escaping @MainActor (PaletteStore) -> Void
    ) -> Command {
        .key(id, title, key, modifiers, layer: .palette, hint: hint) { [weak self] in
            if let palette = self?.palette { perform(palette) }
        }
    }
}
