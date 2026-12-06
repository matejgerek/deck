import DeckCore
import Foundation
import Observation

@MainActor
@Observable
public final class TimeBlockStore {
    public private(set) var menu: TimeBlockMenu?

    private let today: TodayStore
    private let schedule: ScheduleStore
    private let actions: ActionCenter
    private let focus: FocusModel
    private let preferredCalendar: @MainActor () -> CalendarID?
    private let dayEnd: TimeOfDay
    private let defaultMinutes: Int

    public init(
        today: TodayStore,
        schedule: ScheduleStore,
        actions: ActionCenter,
        focus: FocusModel,
        preferredCalendar: @escaping @MainActor () -> CalendarID? = { nil },
        dayEnd: TimeOfDay = TimeOfDay(hour: 18, minute: 30),
        defaultMinutes: Int = 30
    ) {
        self.today = today
        self.schedule = schedule
        self.actions = actions
        self.focus = focus
        self.preferredCalendar = preferredCalendar
        self.dayEnd = dayEnd
        self.defaultMinutes = defaultMinutes
    }

    public func begin() {
        guard menu == nil, let item = today.selectedItem else { return }
        guard !item.isDone else {
            actions.say("That to-do is already done")
            return
        }
        guard let target = target(among: schedule.knownCalendars) else {
            actions.say("No calendar Deck can add events to")
            return
        }
        let now = schedule.now
        let end = dayEnd.on(Day(now, calendar: schedule.calendar), calendar: schedule.calendar) ?? now
        let slots = FreeSlots.find(in: schedule.shownDay?.events ?? [], from: now, until: end, calendar: schedule.calendar)
        guard !slots.isEmpty else {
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
        focus.area = .today
        focus.push(.timeBlockMenu)
    }

    public func move(by offset: Int) {
        guard let menu, !menu.slots.isEmpty else { return }
        let count = menu.slots.count
        self.menu?.selected = (menu.selected + offset + count) % count
    }

    public func pick(at index: Int) {
        guard let menu, menu.slots.indices.contains(index) else { return }
        close()
        let slot = menu.slots[index]
        let end = slot.start.addingTimeInterval(TimeInterval(min(menu.minutes, slot.minutes) * 60))
        schedule.create(
            EventDraft(title: menu.title, start: slot.start, end: end, calendar: menu.calendar.id),
            doneText: "Blocked \(ClockText.range(from: slot.start, to: end)) on your \(menu.calendar.title) calendar",
            failureText: "Couldn't block it on your calendar"
        )
    }

    public func confirm() {
        guard let menu else { return }
        pick(at: menu.selected)
    }

    public func cancel() {
        guard menu != nil else { return }
        close()
    }

    public func register(in registry: CommandRegistry) {
        let block = Command(
            id: CommandID("today.block"),
            title: "Time-block",
            shortcut: KeyShortcut(.character("b")),
            area: .today,
            showsInHints: true,
            hintTitle: "Block",
            isAvailable: { [weak self] in self?.today.selection != nil },
            perform: { [weak self] in self?.begin() }
        )
        let menuCommands = MenuCommands(
            prefix: "today.block.menu",
            layer: .timeBlockMenu,
            count: { [weak self] in self?.menu?.slots.count ?? 0 },
            move: { [weak self] in self?.move(by: $0) },
            pick: { [weak self] in self?.pick(at: $0) },
            confirm: { [weak self] in self?.confirm() },
            cancel: { [weak self] in self?.cancel() }
        ).commands
        let detailBlock = Command(
            id: CommandID("today.detail.block"),
            title: "Time-block",
            shortcut: KeyShortcut(.character("b")),
            layer: .todoDetail,
            isAvailable: { [weak self] in self?.today.detail != nil },
            perform: { [weak self] in self?.begin() }
        )
        registry.register([block], after: TodayStore.deferCommand)
        registry.register([detailBlock])
        registry.register(menuCommands)
    }

    private func target(among calendars: [CalendarInfo]) -> CalendarInfo? {
        let writable = calendars.filter(\.isWritable)
        let preferred = preferredCalendar()
        return writable.first { $0.id == preferred } ?? writable.first
    }

    private func close() {
        menu = nil
        if focus.layer == .timeBlockMenu {
            focus.backOut()
        }
    }
}
