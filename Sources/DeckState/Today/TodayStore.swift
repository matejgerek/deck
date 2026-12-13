import DeckCore
import Foundation
import Observation

@MainActor
@Observable
public final class TodayStore {
    public private(set) var state: CardState<TodaySnapshot> = .empty(reason: "Nothing in Today") {
        didSet { rebuildList() }
    }
    public private(set) var list: CardState<TodayList> = .empty(reason: "Nothing in Today")
    public internal(set) var editing: TodoEditing?
    public internal(set) var deferMenu: DeferMenu?
    public internal(set) var detail: TodoDetail?
    public internal(set) var deadlineMenu: DeadlineMenu?
    public internal(set) var unsavedNotes: [TodoID: String] = [:]
    public internal(set) var notesBase: String?
    public internal(set) var showsDone = false
    public var editText = ""
    @ObservationIgnored public var meetingOpener: (@MainActor (MeetingID) -> Void)?
    var selectedID: TodoID?
    var picksDoneRow = false
    var overrides: [TodoID: TodoOverride] = [:] {
        didSet { rebuildList() }
    }
    var created: [LocalTodo] = [] {
        didSet { rebuildList() }
    }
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
    @ObservationIgnored private var watch: Task<Void, Never>?

    let provider: any TodoProvider
    let actions: ActionCenter
    let focus: FocusModel
    let opener: LinkOpener
    let timing: ActionTiming
    let timeout: Duration
    let writeTimeout: Duration
    let now: @Sendable () -> Date

    public init(
        provider: any TodoProvider,
        actions: ActionCenter = ActionCenter(),
        focus: FocusModel = FocusModel(),
        opener: LinkOpener = .none,
        timing: ActionTiming = ActionTiming(),
        timeout: Duration = .seconds(5),
        writeTimeout: Duration = .seconds(30),
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.provider = provider
        self.actions = actions
        self.focus = focus
        self.opener = opener
        self.timing = timing
        self.timeout = timeout
        self.writeTimeout = writeTimeout
        self.now = now
        focus.onDismiss { [weak self] in self?.windDown() }
    }

    private func rebuildList() {
        list = switch state {
        case let .content(snapshot): .content(build(snapshot))
        case let .degraded(snapshot, reason): .degraded(build(snapshot), reason: reason)
        case let .empty(reason):
            if created.contains(where: { !$0.isUndone }) {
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
            await self?.refresh()
            for await _ in changes {
                await self?.refresh()
            }
        }
    }

    public func reload() {
        Task { [weak self] in await self?.refresh() }
    }

    public func refresh() async {
        let provider = provider
        let health = await provider.health
        let result: Result<TodaySnapshot, any Error>
        do {
            result = .success(try await Deadline.run(within: timeout) { try await provider.today() })
        } catch {
            result = .failure(error)
        }
        state = CardResolver.resolve(
            health: health,
            result: result,
            previous: state,
            isEmpty: { $0.todos.isEmpty },
            emptyReason: "Nothing in Today"
        )
        if case let .success(snapshot) = result {
            reconcile(with: snapshot)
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

    public var currentList: TodayList? {
        switch list {
        case let .content(list), let .degraded(list, _): list
        case .empty, .unavailable: nil
        }
    }

    private func build(_ snapshot: TodaySnapshot) -> TodayList {
        TodayList.build(snapshot, overrides: overrides, created: created, hidden: hidden, lingering: lingering, fresh: fresh)
    }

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
