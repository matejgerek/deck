import AppKit
import DeckState
import DeckUI
import SwiftUI

@MainActor
final class OverlayController {
    private let panel = OverlayPanel()

    init(today: TodayStore, schedule: ScheduleStore) {
        panel.contentView = NSHostingView(rootView: OverlayView(today: today, schedule: schedule))
        panel.onCancel = { [weak self] in self?.hide() }
    }

    func toggle() {
        panel.isVisible ? hide() : show()
    }

    func show() {
        let pointer = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(pointer, $0.frame, false) } ?? NSScreen.main
        if let screen {
            panel.setFrame(screen.frame, display: true)
        }
        panel.orderFrontRegardless()
        panel.makeKey()
    }

    func hide() {
        panel.orderOut(nil)
    }
}
