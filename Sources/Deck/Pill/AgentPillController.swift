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
            of: { [AgentPill.shows(agent.shownPhase), Self.recordingPillShows(recording.phase)].map { $0 && !focus.isPresented } },
            perform: { [weak self] flags in self?.show(flags[0], belowRecording: flags[1]) }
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
