import AppKit
import DeckCore
import DeckState
import SwiftUI

@MainActor
final class OverlayController {
    private let panel = OverlayPanel()
    private let focus: FocusModel
    private let activity: ActivityTracker
    private var previousApp: NSRunningApplication?
    var onDeckLink: (DeepLink) -> Void = { _ in }
    var onShow: () -> Void = {}
    var context: () -> [String: ActivityValue] = { [:] }
    var isVisible: Bool { panel.isVisible }

    init(focus: FocusModel, registry: CommandRegistry, activity: ActivityTracker, content: some View) {
        self.focus = focus
        self.activity = activity
        let router = KeyRouter(registry: registry)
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
            hide(via: "hotkey", source: .key)
        } else {
            show(via: "hotkey", source: .key)
        }
    }

    func show(via: String, source: ActivitySource) {
        let appearing = !panel.isVisible
        if appearing {
            previousApp = Self.frontmostOtherApp()
        }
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
        NSApp.activate()
        panel.orderFrontRegardless()
        panel.makeKey()
        if appearing {
            var properties = context()
            if let bundle = previousApp?.bundleIdentifier { properties["prev_app"] = .string(bundle) }
            activity.overlayShown(via: via, source: source, p: properties)
        }
        onShow()
    }

    func hide(via: String, source: ActivitySource? = nil, restoringFocus: Bool = true) {
        guard panel.isVisible else { return }
        panel.orderOut(nil)
        focus.dismiss()
        activity.overlayHidden(via: via, source: source ?? ActivityOrigin.current?.source ?? .key)
        let previous = previousApp
        previousApp = nil
        guard restoringFocus, NSApp.isActive else { return }
        if !NSApp.windows.contains(where: { $0 !== panel && $0.isVisible && $0.canBecomeKey }) {
            NSApp.hide(nil)
        } else if let previous, !previous.isTerminated {
            previous.activate(from: .current)
        }
    }

    private static func frontmostOtherApp() -> NSRunningApplication? {
        guard let app = NSWorkspace.shared.frontmostApplication, app != .current else { return nil }
        return app
    }

    private func open(_ url: URL) {
        hide(via: "link_open", source: .click)
        if let link = DeepLink(url: url) {
            onDeckLink(link)
        } else {
            NSWorkspace.shared.open(url)
        }
    }
}
