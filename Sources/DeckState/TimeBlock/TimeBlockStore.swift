import DeckCore
import Foundation
import Observation

@MainActor
@Observable
public final class TimeBlockStore {
    public private(set) var menu: TimeBlockMenu?

    let today: TodayStore
    let schedule: ScheduleStore
    let actions: ActionCenter
    let activity: ActivityTracker
    private let focus: FocusModel
    let preferredCalendar: @MainActor () -> CalendarID?
    private let dayEnd: TimeOfDay
    let defaultMinutes: Int

    public init(
        today: TodayStore,
        schedule: ScheduleStore,
        actions: ActionCenter,
        focus: FocusModel,
        preferredCalendar: @escaping @MainActor () -> CalendarID? = { nil },
        dayEnd: TimeOfDay = TimeOfDay(hour: 18, minute: 30),
        defaultMinutes: Int = 30,
        activity: ActivityTracker = ActivityTracker()
    ) {
        self.today = today
        self.schedule = schedule
        self.actions = actions
        self.focus = focus
        self.preferredCalendar = preferredCalendar
        self.dayEnd = dayEnd
        self.defaultMinutes = defaultMinutes
        self.activity = activity
        focus.onDismiss { [weak self] in self?.cancel() }
    }

    public func begin() {
        guard menu == nil, let item = today.selectedItem else {
            if menu == nil { refuse("no_selection") }
            return
        }
        guard !item.isDone else {
            refuse("done")
            actions.say("That to-do is already done")
            return
        }
        guard let target = target(among: schedule.knownCalendars) else {
            refuse("no_calendar")
            actions.say("No calendar Deck can add events to")
            return
        }
        let now = schedule.now
        let end = dayEnd.on(Day(now, calendar: schedule.calendar), calendar: schedule.calendar) ?? now
        let slots = FreeSlots.find(in: schedule.shownDay?.events ?? [], from: now, until: end, calendar: schedule.calendar)
        guard !slots.isEmpty else {
            refuse("no_free_time")
            actions.say("No free time left today")
            return
        }
        menu = TimeBlockMenu(
            todo: item.id,
            title: item.todo.title,
            minutes: item.estimateMinutes ?? defaultMinutes,
            calendar: target,
            slots: slots,
            selected: 0
        )
        var properties: [String: ActivityValue] = [
            "from": today.detail == nil ? "today" : "detail", "slot_count": .int(slots.count),
        ]
        if let estimate = item.estimateMinutes { properties["estimate_min"] = .int(estimate) }
        activity.log("timeblock.opened", .attention, target: .todo(item.id), label: item.todo.title, p: properties)
        focus.area = .today
        focus.push(.timeBlockMenu)
    }

    public func block(into gap: FreeGap) {
        guard let item = today.selectedItem, !item.isDone else {
            refuse("no_selection")
            actions.say("Select an open to-do in Open work first")
            return
        }
        guard let target = target(among: schedule.knownCalendars) else {
            refuse("no_calendar")
            actions.say("No calendar Deck can add events to")
            return
        }
        let start = FreeSlots.roundUp(gap.start, to: Self.gapStep, calendar: schedule.calendar)
        let minutes = min(item.estimateMinutes ?? defaultMinutes, Int(gap.end.timeIntervalSince(start) / 60))
        guard minutes > 0 else { return }
        place(item.id, title: item.todo.title, at: start, minutes: minutes, on: target, properties: [
            "via": "gap", "fits_estimate": .bool(minutes >= (item.estimateMinutes ?? defaultMinutes)),
        ])
    }

    public func move(by offset: Int) {
        menu?.move(by: offset)
    }

    public func pick(at index: Int) {
        guard let menu, menu.slots.indices.contains(index) else { return }
        close(cancelled: false)
        let slot = menu.slots[index]
        place(menu.todo, title: menu.title, at: slot.start, minutes: min(menu.minutes, slot.minutes), on: menu.calendar, properties: [
            "via": "menu", "slot_index": .int(index + 1), "fits_estimate": .bool(menu.fits(slot)),
        ])
    }

    public func cancel() {
        guard menu != nil else { return }
        close(cancelled: true)
    }

    func target(among calendars: [CalendarInfo]) -> CalendarInfo? {
        let writable = calendars.filter(\.isWritable)
        let preferred = preferredCalendar()
        return writable.first { $0.id == preferred } ?? writable.first
    }

    private static let gapStep = 5

    private func close(cancelled: Bool) {
        menu = nil
        focus.remove(.timeBlockMenu, cancelled: cancelled)
    }
}
