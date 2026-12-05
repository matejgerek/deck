import DeckCore
import Foundation
import Observation

@MainActor
@Observable
public final class ScheduleStore {
    public private(set) var state: CardState<ScheduleDay> = .empty(reason: "Nothing scheduled today")
    public private(set) var now: Date
    public private(set) var showsEarlier = false
    var selectedID: EventID?

    let actions: ActionCenter
    let focus: FocusModel
    private let provider: any CalendarProvider
    private let calendar: Calendar
    private let clock: @Sendable () -> Date
    private let timeout: Duration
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
        tick: Duration = .seconds(20),
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.provider = provider
        self.calendar = calendar
        self.timeout = timeout
        self.actions = actions
        self.focus = focus
        self.opener = opener
        self.tick = tick
        self.clock = now
        self.now = now()
    }

    public var agenda: ScheduleAgenda? {
        switch state {
        case let .content(day), let .degraded(day, _): ScheduleAgenda(day: day, now: now, showsEarlier: showsEarlier)
        case .empty, .unavailable: nil
        }
    }

    public var nowStatus: NowStatus? {
        switch state {
        case let .content(day), let .degraded(day, _): ScheduleAgenda(day: day, now: now, showsEarlier: true).status
        case .empty: .clear
        case .unavailable: nil
        }
    }

    public var isFocused: Bool { focus.area == .schedule }

    public var selection: EventID? {
        guard let entries = agenda?.entries, !entries.isEmpty else { return nil }
        if let selectedID, entries.contains(where: { $0.id == selectedID }) { return selectedID }
        return (entries.first { $0.phase != .past } ?? entries.first)?.id
    }

    public func start() {
        guard watch == nil else { return }
        let changes = provider.changes
        watch = Task { [weak self] in
            await self?.refresh()
            for await _ in changes {
                await self?.refresh()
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

    public func reload() {
        Task { [weak self] in await self?.refresh() }
    }

    public func refresh() async {
        let provider = provider
        let moment = clock()
        now = moment
        let start = calendar.startOfDay(for: moment)
        let end = calendar.date(byAdding: .day, value: 1, to: start) ?? start.addingTimeInterval(86_400)
        let day = DateInterval(start: start, end: end)
        let health = await provider.health
        let result: Result<ScheduleDay, any Error>
        do {
            result = .success(try await Deadline.run(within: timeout) {
                async let events = provider.events(in: day)
                async let calendars = provider.calendars()
                let byID = Dictionary(try await calendars.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
                return ScheduleDay(events: try await events, calendars: byID, now: moment)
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
    }

    public func toggleEarlier() {
        showsEarlier.toggle()
    }

    public func select(_ id: EventID) {
        selectedID = id
        focus.area = .schedule
    }

    public func move(by offset: Int) {
        guard let entries = agenda?.entries, !entries.isEmpty else { return }
        let index = selection.flatMap { id in entries.firstIndex { $0.id == id } } ?? 0
        selectedID = entries[max(0, min(entries.count - 1, index + offset))].id
    }

    public func join(_ event: CalendarEvent) {
        guard let link = event.callLink else {
            actions.say("No call link on this event")
            return
        }
        opener.open(link.url)
    }

    public func joinSelected() {
        guard let id = selection, let entry = agenda?.entries.first(where: { $0.id == id }) else { return }
        join(entry.event)
    }
}
