import DeckCore
import Foundation
import Observation

@MainActor
@Observable
public final class TodayStore {
    public private(set) var state: CardState<TodaySnapshot> = .empty(reason: TodayStore.emptyReason) {
        didSet { rebuildList() }
    }
    public private(set) var list: CardState<TodayList> = .empty(reason: TodayStore.emptyReason) {
        didSet { rebuildCursorCache() }
    }
    public internal(set) var editing: TodoEditing?
    public internal(set) var deferMenu: DeferMenu?
    public internal(set) var detail: TodoDetail?
    public internal(set) var deadlineMenu: DeadlineMenu?
    public internal(set) var unsavedNotes: [TodoID: String] = [:]
    public internal(set) var notesBase: String?
    public internal(set) var showsDone = false {
        didSet { if showsDone != oldValue { rebuildCursorCache() } }
    }
    public internal(set) var showsOlder = false {
        didSet { if showsOlder != oldValue { rebuildCursorCache() } }
    }
    public var areas: Set<AreaID>? {
        didSet { if areas != oldValue { rebuildList() } }
    }
    public var copyContext: (@MainActor (Todo) -> Void)?
    public var showsNoArea = true {
        didSet { if showsNoArea != oldValue { rebuildList() } }
    }
    public var editText = "" {
        didSet { noticePlaceToken(after: oldValue) }
    }
    public internal(set) var newTodoPlace: PlaceChoice?
    @ObservationIgnored public var meetingOpener: (@MainActor (MeetingID) -> Void)?
    @ObservationIgnored public weak var places: PlacePickerStore?
    @ObservationIgnored var keepsPlaceToken = false
    var selectedID: TodoID?
    var picksDoneRow = false
    var picksOlderRow = false
    var overrides: [TodoID: TodoOverride] = [:] {
        didSet { rebuildList() }
    }
    var created: [LocalTodo] = [] {
        didSet { rebuildList() }
    }
    var settledCreates: [TodoID: TodoID] = [:]
    var hidden: Set<TodoID> = [] {
        didSet { rebuildList() }
    }
    var lingering: Set<TodoID> = [] {
        didSet { rebuildList() }
    }
    var fresh: Set<TodoID> = [] {
        didSet { rebuildList() }
    }
    @ObservationIgnored var graceTasks: [TodoID: Task<Void, Never>] = [:]
    @ObservationIgnored var graceIntents: [TodoID: TodoGraceIntent] = [:]
    @ObservationIgnored var confirmations: [TodoID: [CheckedContinuation<TodoID?, Never>]] = [:]
    @ObservationIgnored var detailOpened: Date?
    @ObservationIgnored var fieldsActivated = 0
    @ObservationIgnored private var watch: Task<Void, Never>?
    @ObservationIgnored private var suppressRebuild = false
    @ObservationIgnored var cachedCursors: [TodayCursor] = []
    @ObservationIgnored var cachedCursorIndex: [TodayCursor: Int] = [:]

    let provider: any TodoProvider
    let actions: ActionCenter
    let focus: FocusModel
    let opener: LinkOpener
    let timing: ActionTiming
    let timeout: Duration
    let writeTimeout: Duration
    let now: @Sendable () -> Date
    let activity: ActivityTracker

    public init(
        provider: any TodoProvider,
        actions: ActionCenter = ActionCenter(),
        focus: FocusModel = FocusModel(),
        opener: LinkOpener = .none,
        timing: ActionTiming = ActionTiming(),
        timeout: Duration = .seconds(5),
        writeTimeout: Duration = .seconds(30),
        now: @escaping @Sendable () -> Date = { Date() },
        activity: ActivityTracker = ActivityTracker(),
        areas: Set<AreaID>? = nil
    ) {
        self.areas = areas
        self.provider = provider
        self.actions = actions
        self.focus = focus
        self.opener = opener
        self.timing = timing
        self.timeout = timeout
        self.writeTimeout = writeTimeout
        self.now = now
        self.activity = activity
        focus.onDismiss { [weak self] in self?.windDown() }
        activity.watchSelection(in: .today) { [weak self] in self?.focusedItem }
    }

    func rebuildList() {
        guard !suppressRebuild else { return }
        list = switch state {
        case let .content(snapshot): .content(build(snapshot))
        case let .degraded(snapshot, reason): .degraded(build(snapshot), reason: reason)
        case let .empty(reason):
            if created.contains(where: { !$0.isUndone && $0.showsOnBoard }) {
                .content(build(TodaySnapshot(day: Day(now()), todos: [])))
            } else {
                .empty(reason: reason)
            }
        case let .unavailable(reason, fix): .unavailable(reason: reason, fix: fix)
        }
    }

    public var isFocused: Bool { focus.area == .today }

    public func start() {
        guard watch == nil else { return }
        let changes = provider.changes
        watch = Task { [weak self] in
            await self?.refresh(.open)
            for await _ in changes {
                await self?.refresh(.change)
            }
        }
    }

    public func reload(_ trigger: RefreshTrigger = .manual) {
        Task { [weak self] in await self?.refresh(trigger) }
    }

    public func refresh(_ trigger: RefreshTrigger = .change) async {
        let provider = provider
        let started = activity.now()
        let health = await provider.health
        let result: Result<TodaySnapshot, any Error>
        do {
            result = .success(try await Deadline.run(within: timeout) { try await provider.openWork() })
        } catch {
            result = .failure(error)
        }
        activity.noteRefresh("things", trigger: trigger, started: started, result: result)
        suppressRebuild = true
        state = CardResolver.resolve(
            health: health,
            result: result,
            previous: state,
            isEmpty: { $0.todos.isEmpty },
            emptyReason: Self.emptyReason
        )
        activity.noteCard("today", provider: "things", health: health, state: state, result: result)
        if case let .success(snapshot) = result {
            reconcile(with: snapshot)
        }
        suppressRebuild = false
        rebuildList()
        if case .success = result {
            closeDetailIfGone()
        }
    }

    private func windDown() {
        cancelDefer()
        cancelDeadline()
        cancelEdit()
        if editing != nil { endEditing() }
        closeDetail()
    }

    public var currentList: TodayList? { list.value }

    private func build(_ snapshot: TodaySnapshot) -> TodayList {
        let areaByProject = Self.areaLookup(places?.places)
        let parts = TodayListParts(
            overrides: overrides,
            created: created,
            hidden: hidden,
            lingering: lingering,
            fresh: fresh,
            areas: areas,
            showsNoArea: showsNoArea,
            areaOf: { areaByProject[$0] },
            moment: now()
        )
        return TodayList.build(snapshot, parts: parts)
    }

    private static func areaLookup(_ places: Places?) -> [ProjectID: AreaID] {
        guard let places else { return [:] }
        var map: [ProjectID: AreaID] = [:]
        for area in places.areas {
            for project in area.projects {
                map[project.id] = area.id
            }
        }
        return map
    }

    public var isScoped: Bool { areas != nil || !showsNoArea }

    public func isInScope(_ todo: Todo) -> Bool {
        let places = places?.places
        return TodayListParts(areas: areas, showsNoArea: showsNoArea, areaOf: { places?.project($0)?.areaID }).isInScope(todo)
    }

    static let emptyReason = "No open work"
    public static let nowLimit = 3

    private func reconcile(with snapshot: TodaySnapshot) {
        let moment = now()
        let window = TimeInterval(timing.confirm.components.seconds)
        let base = Dictionary(snapshot.todos.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        overrides = overrides.filter { id, override in
            guard let sentAt = override.sentAt else { return true }
            guard let todo = base[id] else { return created.contains { $0.realID == id } && moment.timeIntervalSince(sentAt) < window }
            return !override.isSatisfied(by: todo) && moment.timeIntervalSince(sentAt) < window
        }
        created.removeAll { local in
            guard let realID = local.realID, let createdAt = local.createdAt else { return false }
            return base[realID] != nil || moment.timeIntervalSince(createdAt) >= window
        }
        hidden = hidden.filter { base[$0] != nil }
    }
}
