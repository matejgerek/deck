import DeckCore
import Foundation
import Observation

@MainActor
@Observable
public final class MeetingPanelStore {
    public private(set) var detail: MeetingDetail?
    public private(set) var problem: String?
    public private(set) var tab: MeetingPanelTab = .summary
    public private(set) var selection = 0
    public let meetings: MeetingsStore

    private let pipeline: any MeetingPipeline
    private let focus: FocusModel
    private let timeout: Duration
    @ObservationIgnored private var watch: Task<Void, Never>?

    public init(meetings: MeetingsStore, pipeline: any MeetingPipeline, focus: FocusModel, timeout: Duration = .seconds(5)) {
        self.meetings = meetings
        self.pipeline = pipeline
        self.focus = focus
        self.timeout = timeout
    }

    public var isOpen: Bool {
        detail != nil && focus.layers.contains(.meeting)
    }

    public var suggestions: [SuggestedTodo] {
        detail?.suggestions ?? []
    }

    public var pendingCount: Int {
        suggestions.filter { meetings.display($0) == .pending }.count
    }

    public var selectedSuggestion: SuggestedTodo? {
        let items = suggestions
        guard !items.isEmpty else { return nil }
        return items[min(selection, items.count - 1)]
    }

    public var hasTranscript: Bool {
        !(detail?.transcript?.lines.isEmpty ?? true)
    }

    public var retryStep: PipelineStep? {
        switch detail?.meeting.state {
        case let .failed(step, _)?, let .queued(step)?: step
        default: nil
        }
    }

    public var canRetry: Bool {
        retryStep != nil || meetings.failure != nil
    }

    public func start() {
        guard watch == nil else { return }
        let changes = pipeline.changes
        watch = Task { [weak self] in
            for await _ in changes {
                await self?.reload()
            }
        }
    }

    public func open(_ id: MeetingID) {
        if let known = meetings.detail(for: id) ?? meetings.meeting(id).map({ MeetingDetail(meeting: $0) }) {
            show(known)
            return
        }
        let pipeline = pipeline
        Task { [weak self] in
            guard let self else { return }
            do {
                let detail = try await Deadline.run(within: self.timeout) { try await pipeline.meeting(id) }
                self.show(detail)
            } catch {
                MeetingsLog.state.error("Meeting didn't open: \(String(describing: error), privacy: .public)")
            }
        }
    }

    public func open(_ meeting: Meeting) {
        show(meetings.detail(for: meeting.id) ?? MeetingDetail(meeting: meeting))
    }

    public func close() {
        if focus.layer == .meeting {
            focus.backOut()
        }
        detail = nil
        problem = nil
    }

    public func move(by offset: Int) {
        let count = suggestions.count
        guard count > 0 else { return }
        selection = max(0, min(count - 1, min(selection, count - 1) + offset))
    }

    public func select(_ suggestion: SuggestedTodo) {
        if let index = suggestions.firstIndex(where: { $0.id == suggestion.id }) {
            selection = index
        }
    }

    public func show(_ newTab: MeetingPanelTab) {
        tab = newTab
    }

    public func toggleTab() {
        tab = tab == .summary ? .transcript : .summary
    }

    public func addSelected() {
        guard let suggestion = selectedSuggestion else { return }
        add(suggestion)
    }

    public func skipSelected() {
        guard let suggestion = selectedSuggestion else { return }
        skip(suggestion)
    }

    public func add(_ suggestion: SuggestedTodo) {
        guard let meeting = detail?.meeting else { return }
        select(suggestion)
        meetings.add(suggestion, from: meeting)
        advance()
    }

    public func skip(_ suggestion: SuggestedTodo) {
        guard let meeting = detail?.meeting else { return }
        select(suggestion)
        meetings.skip(suggestion, from: meeting)
        advance()
    }

    public func addAll() {
        guard let detail else { return }
        meetings.addAll(from: detail.meeting, suggestions: detail.suggestions)
    }

    public func retry() {
        guard let detail, let step = retryStep else {
            meetings.retry()
            return
        }
        let id = detail.meeting.id
        self.detail?.meeting.state = .processing(step)
        let pipeline = pipeline
        Task { [weak self] in
            await pipeline.retry(step, of: id)
            await self?.reload()
        }
    }

    public var canDiscard: Bool {
        guard let state = detail?.meeting.state else { return false }
        if case .processing = state { return false }
        return state != .recording
    }

    public func discard() {
        guard canDiscard, let id = detail?.meeting.id else { return }
        let pipeline = pipeline
        let timeout = timeout
        Task { [weak self] in
            do {
                try await Deadline.run(within: timeout) { try await pipeline.discard(id) }
                self?.close()
            } catch {
                self?.problem = "Couldn't move the meeting to the Trash"
            }
        }
    }

    private func show(_ detail: MeetingDetail) {
        self.detail = detail
        problem = nil
        tab = .summary
        selection = max(0, detail.suggestions.firstIndex { meetings.display($0) == .pending } ?? 0)
        if focus.layer != .meeting {
            focus.push(.meeting)
        }
        Task { [weak self] in await self?.reload() }
    }

    private func reload() async {
        guard isOpen, let id = detail?.meeting.id else { return }
        let pipeline = pipeline
        do {
            let fresh = try await Deadline.run(within: timeout) { try await pipeline.meeting(id) }
            guard detail?.meeting.id == id else { return }
            detail = fresh
            problem = nil
        } catch {
            guard detail?.meeting.id == id else { return }
            problem = error is TimeoutError ? "This meeting took too long to load" : "Couldn't load this meeting"
        }
    }

    private func advance() {
        let items = suggestions
        guard !items.isEmpty else { return }
        for step in 1...items.count {
            let index = (selection + step) % items.count
            if meetings.display(items[index]) == .pending {
                selection = index
                return
            }
        }
    }
}
