import AppKit
import DeckCore
import DeckState
import DeckUI
import Foundation

@MainActor
struct Board {
    let actions: ActionCenter
    let today: TodayStore
    let schedule: ScheduleStore

    init(
        todos: any TodoProvider,
        calendar: any CalendarProvider,
        focus: FocusModel,
        registry: CommandRegistry,
        now: @escaping @Sendable () -> Date
    ) {
        let actions = ActionCenter(timing: ActionTiming(grace: Motion.completionGrace, toast: Motion.toast))
        let opener = LinkOpener { NSWorkspace.shared.open($0) }
        self.actions = actions
        today = TodayStore(provider: todos, actions: actions, focus: focus, opener: opener, now: now)
        schedule = ScheduleStore(provider: calendar, actions: actions, focus: focus, opener: opener, now: now)
        today.register(in: registry)
        schedule.register(in: registry)
        actions.register(in: registry)
    }

    func start() {
        today.start()
        schedule.start()
    }
}
