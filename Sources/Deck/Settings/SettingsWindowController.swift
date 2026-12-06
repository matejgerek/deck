import AppKit
import DeckState
import DeckUI
import SwiftUI

@MainActor
final class SettingsWindowController: NSObject, NSWindowDelegate {
    private let model: SettingsModel
    private let onRefresh: @MainActor () -> Void
    private var window: NSWindow?

    init(model: SettingsModel, onRefresh: @escaping @MainActor () -> Void) {
        self.model = model
        self.onRefresh = onRefresh
    }

    var appearance: NSAppearance? {
        didSet { window?.appearance = appearance }
    }

    func show() {
        let window = window ?? makeWindow()
        self.window = window
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
        Task {
            await model.refresh()
            onRefresh()
        }
    }

    func windowDidBecomeKey(_ notification: Notification) {
        Task { await model.refreshSetup() }
    }

    func windowWillClose(_ notification: Notification) {
        if !NSApp.windows.contains(where: { $0 !== window && $0.isVisible }) {
            NSApp.hide(nil)
        }
    }

    private func makeWindow() -> NSWindow {
        let window = NSWindow(contentViewController: NSHostingController(rootView: SettingsView(model: model)))
        window.title = "Deck Settings"
        window.styleMask = [.titled, .closable]
        window.isReleasedWhenClosed = false
        // Summoning the overlay activates Deck. Without this, an open Settings window on another
        // desktop makes macOS switch to that desktop instead of showing the overlay where you are.
        window.collectionBehavior = [.moveToActiveSpace]
        window.appearance = appearance
        window.delegate = self
        window.center()
        return window
    }
}
