import AppKit
import DeckState
import DeckUI
import SwiftUI

@MainActor
final class PillController {
    private let panel = PillPanel()

    init(recording: RecordingStore, triggers: RecordingTriggers, focus: FocusModel, settings: AppSettings) {
        let content = PillContent(recording: recording, triggers: triggers, focus: focus, settings: settings)
        panel.contentView = NSHostingView(rootView: content)
        Watch.changes(of: { Self.shows(recording.phase) && !focus.isPresented }, perform: { [weak self] visible in
            self?.show(visible)
        })
    }

    private func show(_ visible: Bool) {
        guard visible else {
            panel.orderOut(nil)
            return
        }
        if let screen = NSScreen.main ?? NSScreen.screens.first {
            let area = screen.visibleFrame
            let size = NSSize(width: Metrics.pillWindowWidth, height: Metrics.pillWindowHeight)
            let origin = NSPoint(x: area.midX - size.width / 2, y: area.maxY - size.height)
            panel.setFrame(NSRect(origin: origin, size: size), display: true)
        }
        panel.orderFrontRegardless()
    }

    static func shows(_ phase: RecordingPhase) -> Bool {
        switch phase {
        case .prompt, .recording, .failed(_, .stop): true
        case .idle, .processing, .ready, .failed: false
        }
    }
}
