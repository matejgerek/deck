import DeckCore
import Foundation
import Observation

@MainActor
@Observable
public final class ScheduleStore {
    public private(set) var state: CardState<ScheduleDay> = .empty(reason: "Nothing scheduled today")
    public private(set) var now: Date
    private var hasLoaded = false
    public private(set) var showsEarlier = false
    public internal(set) var showsTomorrow = false
    public internal(set) var tomorrow: ScheduleDay?
    public internal(set) var editing: EventEditing?
    public var editTitle = ""
    var selectedRow: ScheduleRowID?
    var localEvents: [LocalEvent] = []
    var settledCreates: [EventID: EventID] = [:]
    var eventOverrides: [EventID: OptimisticOverride<EventEdit>] = [:]
    var hiddenEvents: Set<EventID> = []
    var knownCalendars: [CalendarInfo] = []

    let actions: ActionCenter
    let focus: FocusModel
    let writeQueue = WriteQueue<EventID>()
    let provider: any CalendarProvider
    let calendar: Calendar
    let clock: @Sendable () -> Date
    let timeout: Duration
    let timing: ActionTiming
    let activity: ActivityTracker
    private let opener: LinkOpener
    private let tick: Duration
    @ObservationIgnored private var watch: Task<Void, Never>?
    @ObservationIgnored private var ticker: Task<Void, Never>?

    public init(
        provider: any CalendarProvider,
        calendar: Calendar = .current,
        timeout: Duration = .seconds(5),
        actions: ActionCenter = ActionCenter(),
        focus: FocusModel = FocusModel(),
        opener: LinkOpener = .none,
        timing: ActionTiming = ActionTiming(),
        tick: Duration = .seconds(20),
        now: @escaping @Sendable () -> Date = { Date() },
        activity: ActivityTracker = ActivityTracker()
    ) {
        self.provider = provider
        self.calendar = calendar
        self.timeout = timeout
        self.actions = actions
        self.focus = focus
        self.opener = opener
        self.timing = timing
        self.tick = tick
        self.clock = now
        self.now = now()
        self.activity = activity
        activity.watchSelection(in: .schedule) { [weak self] in self?.focusedItem }
        focus.onDismiss { [weak self] in
            self?.cancelEdit()
            self?.showToday()
        }
    }

    public var agenda: ScheduleAgenda? {
        shownDay.map { ScheduleAgenda(day: $0, now: now, showsEarlier: showsEarlier) }
    }

    public var nowStatus: NowStatus? {
        guard hasLoaded else { return nil }
        if let day = shownDay { return ScheduleAgenda(day: day, now: now, showsEarlier: true).status }
        if case .unavailable = state { return nil }
        return .clear
    }

    var shownDay: ScheduleDay? {
        switch state {
        case let .content(day), let .degraded(day, _): shown(day)
        case .empty: localEvents.contains { !$0.isUndone } ? shown(ScheduleDay(events: [], calendars: [:], now: now)) : nil
        case .unavailable: nil
        }
    }

    public var isFocused: Bool { focus.area == .schedule }

    public func start() {
        guard watch == nil else { return }
        let changes = provider.changes
        watch = Task { [weak self] in
            await self?.refresh(.open)
            for await _ in changes {
                await self?.refresh(.change)
            }
        }
        let tick = tick
        ticker = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: tick)
                guard let self else { return }
                self.now = self.clock()
            }
        }
    }

    public func reload(_ trigger: RefreshTrigger = .manual) {
        Task { [weak self] in await self?.refresh(trigger) }
    }

    public func refresh(_ trigger: RefreshTrigger = .change) async {
        let provider = provider
        let moment = clock()
        let started = activity.now()
        now = moment
        let today = dayInterval(from: calendar.startOfDay(for: moment))
        let health = await provider.health
        let result: Result<ScheduleDay, any Error>
        do {
            result = .success(try await Deadline.run(within: timeout) {
                async let events = provider.events(in: today)
                async let calendars = provider.calendars()
                return ScheduleDay(events: try await events, calendars: try await calendars, now: moment)
            })
        } catch {
            result = .failure(error)
        }
        state = CardResolver.resolve(
            health: health,
            result: result,
            previous: state,
            isEmpty: { $0.events.isEmpty },
            emptyReason: "Nothing scheduled today"
        )
        hasLoaded = true
        activity.noteRefresh("calendar", trigger: trigger, started: started, result: result)
        activity.noteCard("schedule", provider: "calendar", health: health, state: state, result: result)
        if case let .success(day) = result {
            knownCalendars = day.calendarOrder.compactMap { day.calendars[$0] }
            await loadTomorrow(dayInterval(from: today.end), calendars: day)
            reconcile(with: day.events + (tomorrow?.events ?? []))
        }
    }

    public func toggleEarlier() {
        showsEarlier.toggle()
    }

    public func select(_ id: EventID) {
        select(row: .event(id))
    }

    public func select(row id: ScheduleRowID) {
        selectedRow = id
        focus.area = .schedule
    }

    public func move(by offset: Int) {
        let agenda = shownAgenda
        guard let rows = agenda?.rows, !rows.isEmpty else { return }
        let index = selectedRowID(in: agenda).flatMap { id in rows.firstIndex { $0.id == id } } ?? 0
        selectedRow = rows[max(0, min(rows.count - 1, index + offset))].id
    }

    public func join(_ event: CalendarEvent, via: String, withRecord: Bool = false) {
        var properties: [String: ActivityValue] = [
            "via": .string(via),
            "with_record": .bool(withRecord),
            "minutes_from_start": .int(Int(clock().timeIntervalSince(event.start) / 60)),
        ]
        guard let link = event.callLink else {
            properties["reason"] = "no_link"
            activity.log("event.joined", target: .event(event.id), outcome: .failed, label: event.title, p: properties)
            actions.say("No call link on this event")
            return
        }
        properties["service"] = .string(link.service.activityName)
        activity.log("event.joined", target: .event(event.id), outcome: .ok, label: event.title, p: properties)
        opener.open(link.url)
    }

    public func joinSelected() {
        guard let entry = selectedEntry else { return }
        join(entry.event, via: "key_o")
    }
}
