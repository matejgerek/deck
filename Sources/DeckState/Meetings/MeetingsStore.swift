import DeckCore
import Foundation
import Observation

@MainActor
@Observable
public final class MeetingsStore {
    public static let noRecordings = "No recordings yet. Press R during a meeting and suggested to-dos will show up here."

    public private(set) var state: CardState<MeetingsDigest> = .empty(reason: MeetingsStore.noRecordings)
    public internal(set) var failure: String?
    public private(set) var selection = 0
    public internal(set) var addedCount = 0
    public internal(set) var skippedCount = 0

    let pipeline: any MeetingPipeline
    let addTodo: @Sendable (TodoDraft) async throws -> TodoID
    let timeout: Duration
    let writeTimeout: Duration
    let linger: Duration
    let actions: ActionCenter?
    let removeTodo: (@Sendable (TodoID) async throws -> Void)?
    let activity: ActivityTracker
    private let focus: FocusModel
    let now: @Sendable () -> Date
    private var expandedChoice: MeetingID?
    private var hasChosenExpansion = false
    var inFlight: [SuggestionID: SuggestionActivity] = [:]
    var resolved: [SuggestionID: SuggestionDisplay] = [:]
    var lingering: Set<SuggestionID> = []
    public internal(set) var chosenPlaces: [SuggestionID: PlaceChoice] = [:]
    @ObservationIgnored public weak var places: PlacePickerStore?
    @ObservationIgnored var created: [SuggestionID: TodoID] = [:]
    @ObservationIgnored var addedTodos: [SuggestionID: TodoID] = [:]
    @ObservationIgnored var undoRequested: Set<SuggestionID> = []
    @ObservationIgnored var retryAction: (@MainActor () -> Void)?
    @ObservationIgnored private var watch: Task<Void, Never>?

    public init(
        pipeline: any MeetingPipeline,
        focus: FocusModel,
        addTodo: @escaping @Sendable (TodoDraft) async throws -> TodoID,
        timeout: Duration = .seconds(5),
        writeTimeout: Duration = .seconds(30),
        linger: Duration = .milliseconds(1400),
        now: @escaping @Sendable () -> Date = { Date() },
        actions: ActionCenter? = nil,
        removeTodo: (@Sendable (TodoID) async throws -> Void)? = nil,
        activity: ActivityTracker = ActivityTracker()
    ) {
        self.pipeline = pipeline
        self.focus = focus
        self.addTodo = addTodo
        self.timeout = timeout
        self.writeTimeout = writeTimeout
        self.linger = linger
        self.now = now
        self.actions = actions
        self.removeTodo = removeTodo
        self.activity = activity
        activity.watchSelection(in: .meetings) { [weak self] in self?.focusedItem }
    }

    public func start() {
        guard watch == nil else { return }
        let changes = pipeline.changes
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
        let pipeline = pipeline
        let started = activity.now()
        let moment = now()
        let sticky = Set(groups.map(\.id))
        let health = await pipeline.health
        let result: Result<MeetingsDigest, any Error>
        do {
            result = .success(try await Deadline.run(within: timeout) {
                let meetings = try await pipeline.meetings().sorted { $0.start > $1.start }
                let wanted = meetings.filter { $0.pendingSuggestions > 0 || sticky.contains($0.id) }.map(\.id)
                let details = try await withThrowingTaskGroup(of: MeetingDetail.self) { group in
                    for id in wanted {
                        group.addTask { try await pipeline.meeting(id) }
                    }
                    var found: [MeetingID: MeetingDetail] = [:]
                    for try await detail in group {
                        found[detail.meeting.id] = detail
                    }
                    return found
                }
                return MeetingsDigest(meetings: meetings, details: details, now: moment)
            })
        } catch {
            StateLog.state.error("Meetings didn't refresh: \(String(describing: error), privacy: .public)")
            result = .failure(error)
        }
        state = CardResolver.resolve(
            health: health,
            result: result,
            previous: state,
            isEmpty: { $0.meetings.isEmpty },
            emptyReason: Self.noRecordings
        )
        activity.noteRefresh("meetings", trigger: trigger, started: started, result: result)
        activity.noteCard("meetings", provider: "meetings", health: health, state: state, result: result)
        clampSelection()
    }

    public var digest: MeetingsDigest? {
        switch state {
        case let .content(digest), let .degraded(digest, _): digest
        case .empty, .unavailable: nil
        }
    }

    public var latest: Meeting? {
        digest?.meetings.first { $0.state != .recording }
    }

    public var recent: [Meeting] {
        Array(digest?.meetings.prefix(3) ?? [])
    }

    public var groups: [SuggestionGroup] {
        guard let digest else { return [] }
        let visible: [(Meeting, [SuggestedTodo])] = digest.meetings.compactMap { meeting in
            guard let detail = digest.details[meeting.id] else { return nil }
            let shown = detail.suggestions.filter(isVisible)
            return shown.isEmpty ? nil : (meeting, shown)
        }
        let open = hasChosenExpansion ? expandedChoice : visible.first?.0.id
        return visible.map { meeting, suggestions in
            SuggestionGroup(
                meeting: meeting,
                suggestions: suggestions,
                pending: suggestions.filter { display($0) == .pending }.count,
                isExpanded: meeting.id == open
            )
        }
    }

    public var rows: [MeetingsColumnRow] {
        rows(for: groups)
    }

    private func rows(for groups: [SuggestionGroup]) -> [MeetingsColumnRow] {
        var rows: [MeetingsColumnRow] = []
        for group in groups {
            rows.append(.group(group.id))
            if group.isExpanded {
                rows += group.suggestions.filter { display($0) == .pending }.map { .suggestion(group.id, $0.id) }
            }
        }
        return rows + recent.map { .recent($0.id) }
    }

    public var isFocused: Bool {
        focus.area == .meetings
    }

    public var selectedRow: MeetingsColumnRow? {
        isFocused ? cursorRow : nil
    }

    public var cursorRow: MeetingsColumnRow? {
        cursorRow(among: groups)
    }

    public func cursorRow(among groups: [SuggestionGroup]) -> MeetingsColumnRow? {
        let rows = rows(for: groups)
        guard !rows.isEmpty else { return nil }
        return rows[min(selection, rows.count - 1)]
    }

    public var emptyText: String {
        guard let digest, !digest.meetings.isEmpty else { return Self.noRecordings }
        guard addedCount + skippedCount > 0 else { return "Nothing suggested from your recent meetings." }
        let parts = [
            addedCount > 0 ? "\(addedCount) added" : nil,
            skippedCount > 0 ? "\(skippedCount) skipped" : nil,
        ]
        return "All handled. " + parts.compactMap(\.self).joined(separator: ", ") + "."
    }

    public func display(_ suggestion: SuggestedTodo) -> SuggestionDisplay {
        switch inFlight[suggestion.id] {
        case .adding: return .added
        case .skipping: return .skipped
        case nil: break
        }
        if let resolved = resolved[suggestion.id] { return resolved }
        switch suggestion.state {
        case .pending: return .pending
        case .added: return .added
        case .skipped: return .skipped
        }
    }

    public func detail(for meeting: MeetingID) -> MeetingDetail? {
        digest?.details[meeting]
    }

    public func meeting(_ id: MeetingID) -> Meeting? {
        digest?.meetings.first { $0.id == id }
    }

    public func move(by offset: Int) {
        let count = rows.count
        guard count > 0 else { return }
        selection = max(0, min(count - 1, min(selection, count - 1) + offset))
    }

    public func select(_ row: MeetingsColumnRow) {
        if let index = rows.firstIndex(of: row) {
            selection = index
        }
        focus.area = .meetings
    }

    public func toggle(_ meeting: MeetingID) {
        let isOpen = groups.first { $0.id == meeting }?.isExpanded ?? false
        hasChosenExpansion = true
        expandedChoice = isOpen ? nil : meeting
        if let index = rows.firstIndex(of: .group(meeting)) {
            selection = index
        }
    }

    func isVisible(_ suggestion: SuggestedTodo) -> Bool {
        display(suggestion) == .pending || lingering.contains(suggestion.id) || inFlight[suggestion.id] != nil
    }

    func clampSelection() {
        selection = max(0, min(selection, rows.count - 1))
    }
}
