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
    let blocks: TimeBlockStore
    let places: PlacePickerStore

    init(
        todos: any TodoProvider & TodoLibrary,
        calendar: any CalendarProvider,
        focus: FocusModel,
        registry: CommandRegistry,
        activity: ActivityTracker = ActivityTracker(),
        blockCalendar: @escaping @MainActor () -> CalendarID? = { nil },
        opener: LinkOpener = LinkOpener { NSWorkspace.shared.open($0) },
        placeRecents: PlaceRecents = .none,
        now: @escaping @Sendable () -> Date
    ) {
        let actions = ActionCenter(timing: ActionTiming(grace: Motion.completionGrace, toast: Motion.toast), activity: activity)
        self.actions = actions
        today = TodayStore(provider: todos, actions: actions, focus: focus, opener: opener, now: now, activity: activity)
        schedule = ScheduleStore(provider: calendar, actions: actions, focus: focus, opener: opener, now: now, activity: activity)
        blocks = TimeBlockStore(
            today: today,
            schedule: schedule,
            actions: actions,
            focus: focus,
            preferredCalendar: blockCalendar,
            activity: activity
        )
        today.register(in: registry)
        places = PlacePickerStore(library: todos, focus: focus, recents: placeRecents)
        places.register(in: registry)
        today.attachPlaces(places, in: registry)
        blocks.register(in: registry)
        schedule.register(in: registry)
        actions.register(in: registry)
        registry.register(ColumnCommands.make(focus: focus))
        let today = today
        let schedule = schedule
        focus.setSelectable(.today) { today.selection != nil || today.isDoneRowSelected || today.isOlderRowSelected }
        focus.setSelectable(.schedule) { schedule.selectedRowID != nil }
    }

    func start() {
        today.start()
        schedule.start()
        places.start()
    }
}
