import AppKit
import DeckState
import DeckUI
import Observation
import SwiftUI

@MainActor
final class AgentPillController {
    private let panel = PillPanel()
    private let agent: AgentStore
    private let recording: RecordingStore
    private let focus: FocusModel
    private var size = CGSize.zero
    private var belowRecording = false

    init(agent: AgentStore, recording: RecordingStore, focus: FocusModel, open: @escaping @MainActor () -> Void) {
        self.agent = agent
        self.recording = recording
        self.focus = focus
        let content = AgentPillContent(store: agent, open: open) { [weak self] size in self?.resize(size) }
        let hosting = FirstClickHostingView(rootView: content)
        hosting.sizingOptions = []
        panel.contentView = hosting
        panel.ignoresMouseEvents = false
        track()
    }

    // Observed by hand: the release machine's compiler crashes on Watch.changes for this pair of stores.
    private func track() {
        let state = withObservationTracking {
            (
                visible: !focus.isPresented && AgentPill.shows(agent.shownPhase),
                below: !focus.isPresented && Self.recordingPillShows(recording.phase)
            )
        } onChange: { [weak self] in
            Task { @MainActor in self?.track() }
        }
        show(state.visible, belowRecording: state.below)
    }

    private func show(_ visible: Bool, belowRecording: Bool) {
        self.belowRecording = belowRecording
        guard visible else {
            panel.orderOut(nil)
            return
        }
        place()
        panel.orderFrontRegardless()
    }

    private func resize(_ size: CGSize) {
        self.size = size
        place()
    }

    private func place() {
        guard size != .zero, let screen = NSScreen.main ?? NSScreen.screens.first else { return }
        let area = screen.visibleFrame
        let drop = Spacing.pillTop + (belowRecording ? Metrics.pillHeight + Metrics.agentPillGap : 0)
        let origin = NSPoint(x: area.midX - size.width / 2, y: area.maxY - drop - size.height)
        panel.setFrame(NSRect(origin: origin, size: size), display: true)
    }

    private static func recordingPillShows(_ phase: RecordingPhase) -> Bool {
        switch phase {
        case .prompt, .recording: true
        case .idle, .processing, .ready, .failed: false
        }
    }
}
