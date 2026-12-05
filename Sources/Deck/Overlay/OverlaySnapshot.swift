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
        let actions = ActionCenter()
        let today = TodayStore(provider: world.todos, actions: actions, focus: focus, now: { now })
        let schedule = ScheduleStore(provider: world.calendar, actions: actions, focus: focus, now: { now })
        await today.refresh()
        await schedule.refresh()
        let size = NSSize(width: 1440, height: 900)
        let isLight = ProcessInfo.processInfo.environment["DECK_APPEARANCE"] == "light"
        let desk = isLight
            ? Color(.sRGB, red: 0.788, green: 0.808, blue: 0.839)
            : Color(.sRGB, red: 0.106, green: 0.133, blue: 0.188)
        let view = NSHostingView(rootView: board(today: today, schedule: schedule, actions: actions)
            .frame(width: size.width, height: size.height)
            .background(desk)
            .environment(\.colorScheme, isLight ? .light : .dark))
        view.frame = NSRect(origin: .zero, size: size)
        view.appearance = NSAppearance(named: isLight ? .aqua : .darkAqua)
        view.layoutSubtreeIfNeeded()
        try? await Task.sleep(for: .milliseconds(300))
        view.layoutSubtreeIfNeeded()
        guard let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { return 1 }
        view.cacheDisplay(in: view.bounds, to: rep)
        guard let png = rep.representation(using: .png, properties: [:]), (try? png.write(to: url)) != nil else { return 1 }
        return 0
    }

    private static func board(today: TodayStore, schedule: ScheduleStore, actions: ActionCenter) -> some View {
        ZStack(alignment: .bottom) {
            HStack(alignment: .top, spacing: Spacing.columnGap) {
                Color.clear.frame(width: Metrics.leftColumn)
                TodayCard(store: today)
                    .frame(width: Metrics.centreColumn, alignment: .top)
                VStack(spacing: Spacing.xxl) {
                    NowCard(schedule: schedule, today: today)
                    ScheduleCard(store: schedule)
                }
                .frame(width: Metrics.rightColumn, alignment: .top)
            }
            .padding(.top, Metrics.overlayTop)
            .padding(.bottom, Metrics.overlayBottom)
            .frame(maxHeight: .infinity, alignment: .top)
            ToastView(actions: actions).padding(.bottom, Metrics.toastBottom)
        }
    }
}
