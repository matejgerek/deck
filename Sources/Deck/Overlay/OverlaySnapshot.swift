import AppKit
import DeckFixtures
import DeckState
import DeckUI
import SwiftUI

@MainActor
enum OverlaySnapshot {
    static func render(_ scenario: FixtureScenario, to url: URL) async -> Int32 {
        let world = FixtureWorld(scenario: scenario)
        let now = world.now
        let focus = FocusModel()
        let registry = CommandRegistry(focus: focus)
        ShellCommands.register(in: registry, focus: focus, hide: {}, openSettings: {}, quit: {})
        let today = TodayStore(provider: world.todos)
        let schedule = ScheduleStore(provider: world.calendar, now: { now })
        await today.refresh()
        await schedule.refresh()
        let size = NSSize(width: 1440, height: 900)
        let view = NSHostingView(rootView: OverlayContent.make(registry: registry, today: today, schedule: schedule)
            .background(Color(.sRGB, red: 0.106, green: 0.133, blue: 0.188))
            .environment(\.colorScheme, .dark))
        view.frame = NSRect(origin: .zero, size: size)
        view.appearance = NSAppearance(named: .darkAqua)
        view.layoutSubtreeIfNeeded()
        try? await Task.sleep(for: .milliseconds(300))
        view.layoutSubtreeIfNeeded()
        guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return 1 }
        view.cacheDisplay(in: view.bounds, to: rep)
        guard let png = rep.representation(using: .png, properties: [:]), (try? png.write(to: url)) != nil else { return 1 }
        return 0
    }
}
