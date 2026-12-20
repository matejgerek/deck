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
        let content = AgentPillContent(store: agent, focus: focus, open: open) { [weak self] size in self?.resize(size) }
        let hosting = FirstClickHostingView(rootView: content)
        hosting.sizingOptions = []
        panel.contentView = hosting
        panel.ignoresMouseEvents = false
        Watch.changes(of: {
            let visible = !focus.isPresented && AgentPill.shows(agent.shownPhase)
            let below = !focus.isPresented && PillController.shows(recording.phase)
            return visible ? (below ? 2 : 1) : 0
        }, perform: { [weak self] state in
            self?.show(state > 0, belowRecording: state == 2)
        })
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
}
