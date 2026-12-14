import DeckCore
import Foundation
import Observation

@MainActor
@Observable
public final class MeetingPanelStore {
    public internal(set) var detail: MeetingDetail? {
        didSet {
            transcriptVersion &+= 1
            invalidateFindCache()
        }
    }
    public internal(set) var problem: String?
    public private(set) var tab: MeetingPanelTab = .summary
    public private(set) var selection = 0
    public private(set) var justCopied = false
    public private(set) var justCopiedSummary = false
    public private(set) var highlightedLine: Int?
    public var findQuery = "" {
        didSet {
            findMatch = 0
            cachedFindMatches = nil
        }
    }
    public internal(set) var findMatch = 0
    public internal(set) var speakerFilter: String? {
        didSet {
            cachedVisibleLines = nil
            cachedFindMatches = nil
        }
    }
    public internal(set) var renamingSpeaker: String?
    public var renameText = "" {
        didSet { renameChoice = 0 }
    }
    public internal(set) var renameChoice = 0
    public let meetings: MeetingsStore

    let pipeline: any MeetingPipeline
    let focus: FocusModel
    let timeout: Duration
    let actions: ActionCenter?
    let copier: TextCopier
    let leave: @MainActor () -> Void
    let copiedBeat: Duration
    let highlightBeat: Duration
    let activity: ActivityTracker
    @ObservationIgnored private var watch: Task<Void, Never>?
    @ObservationIgnored private var leaving: Task<Void, Never>?
    @ObservationIgnored private var fading: Task<Void, Never>?
    @ObservationIgnored private var pendingSentence: String?
    @ObservationIgnored var transcriptVersion = 0
    @ObservationIgnored var cachedSpeakerShares: (version: Int, shares: [SpeakerShare])?
    @ObservationIgnored var cachedVisibleLines: (version: Int, filter: String?, lines: [Int])?
    @ObservationIgnored var cachedFindMatches: (version: Int, filter: String?, needle: String, matches: [Int])?

    public init(
        meetings: MeetingsStore,
        pipeline: any MeetingPipeline,
        focus: FocusModel,
        actions: ActionCenter? = nil,
        copier: TextCopier = .none,
        leave: @escaping @MainActor () -> Void = {},
        timeout: Duration = .seconds(5),
        copiedBeat: Duration = .milliseconds(600),
        highlightBeat: Duration = .milliseconds(2400),
        activity: ActivityTracker = ActivityTracker()
    ) {
        self.meetings = meetings
        self.pipeline = pipeline
        self.focus = focus
        self.actions = actions
        self.copier = copier
        self.leave = leave
        self.timeout = timeout
        self.copiedBeat = copiedBeat
        self.highlightBeat = highlightBeat
        self.activity = activity
        focus.onDismiss { [weak self] in self?.close() }
    }

    func invalidateFindCache() {
        cachedSpeakerShares = nil
        cachedVisibleLines = nil
        cachedFindMatches = nil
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

    public var hasSummary: Bool {
        !(detail?.summary?.points.isEmpty ?? true)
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

    public func open(_ id: MeetingID, via: MeetingOpenVia?) {
        if let known = meetings.detail(for: id) ?? meetings.meeting(id).map({ MeetingDetail(meeting: $0) }) {
            show(known, via: via)
            return
        }
        let pipeline = pipeline
        Task { [weak self] in
            guard let self else { return }
            do {
                let detail = try await Deadline.run(within: self.timeout) { try await pipeline.meeting(id) }
                self.show(detail, via: via)
            } catch {
                StateLog.state.error("Meeting didn't open: \(String(describing: error), privacy: .public)")
            }
        }
    }

    public func open(_ meeting: Meeting, at sentence: String? = nil, via: MeetingOpenVia) {
        show(meetings.detail(for: meeting.id) ?? MeetingDetail(meeting: meeting), at: sentence, via: via)
    }

    public func close() {
        if isFinding { closeFind() }
        for layer in [FocusLayer.meetingDelete, .transcriptFind, .speakerRename, .meeting] {
            focus.remove(layer, cancelled: layer != .meeting)
        }
        leaving?.cancel()
        fading?.cancel()
        justCopied = false
        justCopiedSummary = false
        highlightedLine = nil
        pendingSentence = nil
        resetTranscriptTools()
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
        guard tab != newTab else { return }
        if newTab != .transcript, isFinding { closeFind() }
        tab = newTab
        logTab()
    }

    public func copyTranscript() {
        guard let transcript = detail?.transcript, !transcript.lines.isEmpty else { return }
        copier.copy(TranscriptText.plain(transcript))
        logCopy("transcript")
        justCopied = true
        leaveAfterCopy()
    }

    public func copySummary() {
        guard let detail, hasSummary else { return }
        let accepted = detail.suggestions.filter { meetings.display($0) == .added }
        copier.copy(SummaryText.markdown(detail, accepted: accepted))
        logCopy("summary")
        justCopiedSummary = true
        leaveAfterCopy()
    }

    private func leaveAfterCopy() {
        leaving?.cancel()
        let beat = copiedBeat
        leaving = Task { [weak self] in
            try? await Task.sleep(for: beat)
            guard !Task.isCancelled, let self else { return }
            self.justCopied = false
            self.justCopiedSummary = false
            self.leave()
        }
    }

    public func toggleTab() {
        tab = tab == .summary ? .transcript : .summary
        logTab()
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
        meetings.add(suggestion, from: meeting, surface: "panel")
        advance()
    }

    public func skip(_ suggestion: SuggestedTodo) {
        guard let meeting = detail?.meeting else { return }
        select(suggestion)
        meetings.skip(suggestion, from: meeting, surface: "panel")
        advance()
    }

    public func addAll() {
        guard let detail else { return }
        meetings.addAll(from: detail.meeting, suggestions: detail.suggestions, surface: "panel")
    }

    public func retry() {
        guard let detail, let step = retryStep else {
            meetings.retry()
            return
        }
        let id = detail.meeting.id
        activity.log("pipeline.retried", target: .meeting(id), p: ["step": .string(step.rawValue), "via": "manual"])
        self.detail?.meeting.state = .processing(step)
        let pipeline = pipeline
        Task { [weak self] in
            await pipeline.retry(step, of: id)
            await self?.reload()
        }
    }

    public var canDiscard: Bool {
        detail != nil
    }

    private func show(_ detail: MeetingDetail, at sentence: String? = nil, via: MeetingOpenVia?) {
        if let via { logOpen(detail, via: via) }
        self.detail = detail
        problem = nil
        tab = .summary
        highlightedLine = nil
        pendingSentence = sentence
        resetTranscriptTools()
        selection = max(0, detail.suggestions.firstIndex { meetings.display($0) == .pending } ?? 0)
        if focus.layer != .meeting {
            focus.push(.meeting)
        }
        reveal()
        Task { [weak self] in await self?.reload() }
    }

    private func reveal() {
        guard let sentence = pendingSentence, let transcript = detail?.transcript else { return }
        pendingSentence = nil
        guard detail?.meeting.state == .ready, let line = TranscriptText.line(matching: sentence, in: transcript) else { return }
        tab = .transcript
        highlightedLine = line
        fading?.cancel()
        let beat = highlightBeat
        fading = Task { [weak self] in
            try? await Task.sleep(for: beat)
            guard !Task.isCancelled else { return }
            self?.highlightedLine = nil
        }
    }

    func resetTranscriptTools() {
        findQuery = ""
        speakerFilter = nil
        renamingSpeaker = nil
        renameText = ""
    }

    func reload() async {
        guard isOpen, let id = detail?.meeting.id else { return }
        let pipeline = pipeline
        do {
            let fresh = try await Deadline.run(within: timeout) { try await pipeline.meeting(id) }
            guard detail?.meeting.id == id else { return }
            detail = fresh
            problem = nil
            reveal()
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
