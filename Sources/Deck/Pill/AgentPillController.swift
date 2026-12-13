import AppKit
import DeckState
import DeckUI
import SwiftUI

@MainActor
final class AgentPillController {
    private let panel = PillPanel()
    private var size = CGSize.zero
    private var belowRecording = false

    init(agent: AgentStore, recording: RecordingStore, focus: FocusModel, open: @escaping @MainActor () -> Void) {
        let content = AgentPillContent(store: agent, open: open) { [weak self] size in self?.resize(size) }
        let hosting = FirstClickHostingView(rootView: content)
        hosting.sizingOptions = []
        panel.contentView = hosting
        panel.ignoresMouseEvents = false
        Watch.changes(
            of: { !focus.isPresented && AgentPill.shows(agent.shownPhase) },
            perform: { [weak self] visible in self?.show(visible, belowRecording: self?.belowRecording ?? false) }
        )
        Watch.changes(
            of: { !focus.isPresented && Self.recordingPillShows(recording.phase) },
            perform: { [weak self] below in self?.moveBelowRecording(below) }
        )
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

    private func moveBelowRecording(_ below: Bool) {
        belowRecording = below
        if panel.isVisible { place() }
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
