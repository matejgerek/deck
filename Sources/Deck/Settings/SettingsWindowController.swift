import AppKit
import DeckCore
import DeckState
import DeckUI
import SwiftUI

@MainActor
final class SettingsWindowController: NSObject, NSWindowDelegate {
    private let model: SettingsModel
    private let onRefresh: @MainActor () -> Void
    private let activity: ActivityTracker
    private var window: NSWindow?
    private var refreshing: Task<Void, Never>?

    init(model: SettingsModel, activity: ActivityTracker, onRefresh: @escaping @MainActor () -> Void) {
        self.model = model
        self.activity = activity
        self.onRefresh = onRefresh
    }

    var appearance: NSAppearance? {
        didSet { window?.appearance = appearance }
    }

    func show(via: String, source: ActivitySource) {
        activity.log("setting.window_opened", origin: source == .auto ? .system : .user(source), p: ["via": .string(via)])
        let window = window ?? makeWindow()
        self.window = window
        NSApp.activate()
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
        refresh()
    }

    func windowDidBecomeKey(_ notification: Notification) {
        refresh()
    }

    private func refresh() {
        guard refreshing == nil else { return }
        refreshing = Task {
            await model.refresh()
            onRefresh()
            refreshing = nil
        }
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
