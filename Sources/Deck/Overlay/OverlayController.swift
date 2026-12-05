import AppKit
import DeckState
import SwiftUI

@MainActor
final class OverlayController {
    private let panel = OverlayPanel()
    private let focus: FocusModel
    var onDeckLink: (DeepLink) -> Void = { _ in }
    var onShow: () -> Void = {}
    var isVisible: Bool { panel.isVisible }

    init(focus: FocusModel, registry: CommandRegistry, content: some View) {
        self.focus = focus
        let router = KeyRouter(registry: registry, focus: focus) { [weak self] in self?.hide() }
        panel.contentView = NSHostingView(rootView: content.environment(\.openURL, OpenURLAction { [weak self] url in
            self?.open(url)
            return .handled
        }))
        panel.onKey = { [weak panel] event in
            guard let panel else { return false }
            return router.route(event, in: panel)
        }
    }

    var appearance: NSAppearance? {
        get { panel.appearance }
        set { panel.appearance = newValue }
    }

    func toggle() {
        if panel.isVisible {
            hide()
        } else {
            show()
        }
    }

    func show() {
        if NSApp.isHidden {
            NSApp.unhideWithoutActivation()
        }
        let pointer = NSEvent.mouseLocation
        let screen = NSScreen.screens.first { NSMouseInRect(pointer, $0.frame, false) } ?? NSScreen.main
        if let screen {
            panel.setFrame(screen.frame, display: true)
        }
        focus.summon()
        panel.makeFirstResponder(panel.contentView)
        panel.orderFrontRegardless()
        panel.makeKey()
        onShow()
    }

    func hide() {
        guard panel.isVisible else { return }
        panel.orderOut(nil)
        focus.dismiss()
        if NSApp.isActive, !NSApp.windows.contains(where: { $0 !== panel && $0.isVisible && $0.canBecomeKey }) {
            NSApp.hide(nil)
        }
    }

    private func open(_ url: URL) {
        hide()
        if let link = DeepLink(url: url) {
            onDeckLink(link)
        } else {
            NSWorkspace.shared.open(url)
        }
    }
}
