import DeckCore
import Foundation
import Observation

@MainActor
@Observable
public final class PaletteStore {
    public static let openCommand = CommandID("palette.open")

    public var query = "" {
        didSet {
            queryChanged()
            noticePlaceToken(after: oldValue)
        }
    }
    public private(set) var place: PlaceChoice?
    @ObservationIgnored public weak var places: PlacePickerStore?
    @ObservationIgnored private var keepsPlaceToken = false

    public private(set) var selection = 0
    public private(set) var meetingHits: [MeetingSearchHit] = []
    public private(set) var searchProblem: String?

    private let registry: CommandRegistry
    private let focus: FocusModel
    private let pipeline: any MeetingPipeline
    private let panel: MeetingPanelStore
    private let todos: @MainActor () -> [Todo]
    private let addTodo: @MainActor (String, PlaceChoice?) -> Void
    private let selectTodo: @MainActor (TodoID) -> Void
    private let debounce: Duration
    private let timeout: Duration
    private let limit = 12
    private var commands: [PaletteItem] = []
    @ObservationIgnored private var search: Task<Void, Never>?
    @ObservationIgnored private var didRun = false
    private let activity: ActivityTracker

    public init(
        registry: CommandRegistry,
        focus: FocusModel,
        pipeline: any MeetingPipeline,
        panel: MeetingPanelStore,
        todos: @escaping @MainActor () -> [Todo],
        addTodo: @escaping @MainActor (String, PlaceChoice?) -> Void,
        selectTodo: @escaping @MainActor (TodoID) -> Void,
        debounce: Duration = .milliseconds(150),
        timeout: Duration = .seconds(3),
        activity: ActivityTracker = ActivityTracker()
    ) {
        self.registry = registry
        self.focus = focus
        self.pipeline = pipeline
        self.panel = panel
        self.todos = todos
        self.addTodo = addTodo
        self.selectTodo = selectTodo
        self.debounce = debounce
        self.timeout = timeout
        self.activity = activity
        focus.onDismiss { [weak self] in self?.close() }
    }

    public var isOpen: Bool {
        focus.layers.contains(.palette)
    }

    public var isFrontmost: Bool {
        focus.layer == .palette
    }

    public var items: [PaletteItem] {
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        let words = Self.words(text)
        guard !words.isEmpty else { return commands }
        var items = [PaletteItem(.add(text))]
        items += commands.filter { item in
            guard case let .command(_, title, _) = item.kind else { return false }
            return Self.matches(title, words)
        }
        items += todos()
            .filter { $0.status == .open && Self.matches(Self.haystack($0), words) }
            .map { PaletteItem(.todo($0)) }
        items += meetingHits.map { PaletteItem(.meeting($0)) }
        return Array(items.prefix(limit))
    }

    public var selectedItem: PaletteItem? {
        let items = items
        guard !items.isEmpty else { return nil }
        return items[min(selection, items.count - 1)]
    }

    public func open() {
        guard !isOpen else { return }
        commands = registry.available
            .filter { $0.id != Self.openCommand && !Self.isNavigation($0.shortcut) }
            .map { PaletteItem(.command($0.id, title: $0.title, shortcut: $0.shortcut)) }
        query = ""
        didRun = false
        activity.log("palette.opened", .attention)
        focus.push(.palette)
    }

    public func close() {
        guard isOpen else { return }
        let length = query.trimmingCharacters(in: .whitespacesAndNewlines).count
        if length > 0 {
            activity.log(
                "meeting.searched",
                .attention,
                p: ["where": "palette", "hits": .int(meetingHits.count), "timed_out": .bool(searchTimedOut)]
            )
        }
        activity.log("palette.closed", .attention, p: ["ran": .bool(didRun), "query_len": .int(length)])
        focus.remove(.palette, cancelled: !didRun)
        search?.cancel()
        query = ""
        place = nil
    }

    public func toggle() {
        if isOpen {
            close()
        } else {
            open()
        }
    }

    public func move(by offset: Int) {
        let count = items.count
        guard count > 0 else { return }
        selection = (min(selection, count - 1) + offset + count) % count
    }

    public func select(_ item: PaletteItem) {
        if let index = items.firstIndex(of: item) {
            selection = index
        }
    }

    public func run() {
        guard isOpen, let item = selectedItem else { return }
        run(item)
    }

    public func run(_ item: PaletteItem) {
        guard isOpen else { return }
        logRun(item)
        didRun = true
        let place = place
        close()
        switch item.kind {
        case let .add(text): registry.run(CommandID("palette.add"), source: .palette) { addTodo(text, place) }
        case let .command(id, _, _): registry.perform(id, source: .palette)
        case let .todo(todo): registry.run(CommandID("palette.todo"), source: .palette) { selectTodo(todo.id) }
        case let .meeting(hit):
            registry.run(CommandID("palette.meeting"), source: .palette) { panel.open(hit.meeting, at: hit.sentence, via: .palette) }
        }
    }

    private func logRun(_ item: PaletteItem) {
        let shown = items
        let kind: String = switch item.kind {
        case .add: "add"
        case .command: "command"
        case .todo: "todo"
        case .meeting: "meeting"
        }
        var properties: [String: ActivityValue] = [
            "kind": .string(kind),
            "query_len": .int(query.trimmingCharacters(in: .whitespacesAndNewlines).count),
            "commands": .int(shown.filter { if case .command = $0.kind { true } else { false } }.count),
            "todos": .int(shown.filter { $0.group == .todos }.count),
            "meetings": .int(shown.filter { $0.group == .meetings }.count),
        ]
        if let index = shown.firstIndex(of: item) { properties["rank"] = .int(index + 1) }
        activity.log("palette.ran", p: properties)
    }

    private func noticePlaceToken(after previous: String) {
        guard isOpen, !keepsPlaceToken, let picker = places, !picker.isOpen,
              let token = PlaceToken.typed(query, after: previous) else { return }
        let typed = query
        query = token.text
        picker.open(
            "Add to",
            action: "Choose",
            current: place?.place ?? .noProjectOrArea,
            filter: token.filter,
            onPick: { [weak self] choice in
                self?.place = choice.place == .noProjectOrArea ? nil : choice
            },
            onCancel: { [weak self] in
                guard let self, self.isOpen else { return }
                self.keepsPlaceToken = true
                self.query = typed
                self.keepsPlaceToken = false
            }
        )
    }

    private var searchTimedOut: Bool {
        searchProblem == Self.slowSearch
    }

    private func queryChanged() {
        selection = 0
        search?.cancel()
        let text = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !Self.words(text).isEmpty else {
            meetingHits = []
            searchProblem = nil
            return
        }
        let pipeline = pipeline
        let debounce = debounce
        let timeout = timeout
        search = Task { [weak self] in
            try? await Task.sleep(for: debounce)
            guard !Task.isCancelled else { return }
            do {
                let hits = try await Deadline.run(within: timeout) { try await pipeline.search(text) }
                guard !Task.isCancelled else { return }
                self?.meetingHits = hits
                self?.searchProblem = nil
            } catch {
                guard !Task.isCancelled else { return }
                self?.meetingHits = []
                self?.searchProblem = error is TimeoutError ? Self.slowSearch : "Couldn't search meetings"
                self?.activity.log("palette.search_failed", .attention, p: ["timed_out": .bool(error is TimeoutError)])
            }
        }
    }

    private static let slowSearch = "Meeting search took too long"

    private static func words(_ text: String) -> [String] {
        text.lowercased().split(whereSeparator: \.isWhitespace).map(String.init)
    }

    private static func haystack(_ todo: Todo) -> String {
        ([todo.title, todo.project, todo.area].compactMap(\.self) + todo.tags).joined(separator: " ")
    }

    private static func matches(_ text: String, _ words: [String]) -> Bool {
        let haystack = text.lowercased()
        return words.allSatisfy(haystack.contains)
    }

    private static func isNavigation(_ shortcut: KeyShortcut?) -> Bool {
        switch shortcut?.key {
        case .up?, .down?, .left?, .right?, .tab?, .enter?, .space?: true
        default: false
        }
    }
}
