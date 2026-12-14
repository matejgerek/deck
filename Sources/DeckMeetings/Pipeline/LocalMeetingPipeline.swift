import DeckCore
import Foundation

public actor LocalMeetingPipeline: MeetingPipeline {
    let library: MeetingLibrary
    let transcriptStep: TranscriptStep
    let summaryStep: SummaryStep
    let timeouts: PipelineTimeouts
    let ledger: SpendLedger?
    let maximumAttempts = 3
    private let broadcaster = Broadcaster<Void>()
    private let stepBroadcaster = Broadcaster<PipelineStepReport>(buffering: .unbounded)
    private var openedIndex: MeetingIndex?
    private var running: Set<MeetingID> = []
    private var work: [MeetingID: Task<Void, Never>] = [:]
    private(set) var deleted: Set<MeetingID> = []
    private var wake: Task<Void, Never>?
    private(set) var reports: [MeetingID: [StepReport]] = [:]
    var transcriptCache: [MeetingID: (modified: Date, transcript: Transcript)] = [:]
    var summaryCache: [MeetingID: (modified: Date, summary: SummaryFile)] = [:]

    public init(
        base: URL,
        apiKey: @escaping @Sendable () -> String?,
        claude: URL? = nil,
        claudeModel: String = "sonnet",
        languageHints: [String] = [],
        userName: @escaping @Sendable () -> String? = { nil },
        removeFillers: @escaping @Sendable () -> Bool = { true },
        timeouts: PipelineTimeouts = PipelineTimeouts()
    ) {
        let library = MeetingLibrary(base: base)
        let ledger = SpendLedger(url: library.spendURL)
        let transcriber = GeminiTranscriber(
            apiKey: apiKey,
            cache: ResponseCache(directory: library.cacheURL.appending(path: "transcription", directoryHint: .isDirectory)),
            ledger: ledger,
            languageCodes: languageHints
        )
        self.init(
            library: library,
            transcriber: transcriber,
            extractor: ClaudeExtractor(executable: claude, model: claudeModel, ledger: ledger),
            userName: userName,
            removeFillers: removeFillers,
            timeouts: timeouts,
            audioLimit: nil,
            ledger: ledger
        )
    }

    init(
        library: MeetingLibrary,
        transcriber: any TranscriptionProvider,
        extractor: any Extractor,
        userName: @escaping @Sendable () -> String?,
        removeFillers: @escaping @Sendable () -> Bool = { true },
        timeouts: PipelineTimeouts,
        audioLimit: Double?,
        ledger: SpendLedger? = nil
    ) {
        self.library = library
        self.transcriptStep = TranscriptStep(transcriber: transcriber, audioLimit: audioLimit, removeFillers: removeFillers)
        self.summaryStep = SummaryStep(extractor: extractor, userName: userName)
        self.timeouts = timeouts
        self.ledger = ledger
    }

    public nonisolated var changes: AsyncStream<Void> { broadcaster.stream() }
    public nonisolated var stepReports: AsyncStream<PipelineStepReport> { stepBroadcaster.stream() }

    public var health: Health {
        do {
            _ = try index()
        } catch {
            return .unavailable(
                reason: "Meeting storage can't be opened",
                fix: HealthFix(title: "Show the meetings folder", url: library.base)
            )
        }
        guard transcriptStep.transcriber.isReady else {
            return .unavailable(reason: "Transcription needs a Gemini API key", fix: .inSettings("Add a Gemini API key in Settings"))
        }
        guard summaryStep.extractor.isReady else {
            return .degraded(reason: "Summaries need Claude Code. Install it so the claude command is on your PATH")
        }
        return .ok
    }

    public func newMeeting(_ draft: MeetingDraft) async throws -> Meeting {
        let id = library.newID(start: draft.start)
        let folder = library.folder(id)
        let file = MeetingFile(
            id: id, title: draft.title, start: draft.start, event: draft.event, people: draft.people,
            languages: [], durationSeconds: nil, audioFolder: nil, recording: true, created: Date()
        )
        try folder.write(file)
        try index().upsert(file, audioFolder: folder.audioFolder(for: file))
        changed()
        guard let meeting = try index().meeting(id) else { throw MeetingsError.meetingNotFound(id) }
        return meeting
    }

    public func process(_ meeting: MeetingID) async {
        guard !running.contains(meeting), !deleted.contains(meeting) else { return }
        running.insert(meeting)
        let task = Task { await self.processSteps(meeting) }
        work[meeting] = task
        await task.value
        work[meeting] = nil
        running.remove(meeting)
    }

    private func processSteps(_ meeting: MeetingID) async {
        do {
            let folder = library.folder(meeting)
            guard var file = try folder.readMeeting() else { throw MeetingsError.meetingNotFound(meeting) }
            if file.recording || file.durationSeconds == nil {
                file.recording = false
                file.durationSeconds = try? transcriptStep.layout(of: folder.audioFolder(for: file)).duration
                try folder.write(file)
            }
            try index().upsert(file, audioFolder: folder.audioFolder(for: file))
            let jobs = try index().jobs(meeting)
            let steps = try pendingSteps(folder).prefix { !stopped($0, in: jobs) }
            for step in steps {
                let row = JobRow(meeting: meeting, step: step, status: .pending, attempts: attempts(step, in: jobs), lastError: nil)
                try index().setJob(row)
            }
            changed()
            for step in steps {
                guard !Task.isCancelled, await run(step, of: meeting) else { break }
            }
        } catch {
            let reason = MeetingsError.wrap(error).reason
            MeetingsLog.logger.error("Processing \(meeting.rawValue, privacy: .public) stopped: \(reason, privacy: .public)")
        }
    }

    public func retry(_ step: PipelineStep, of meeting: MeetingID) async {
        if let active = work[meeting] {
            active.cancel()
            await active.value
        }
        transcriptCache[meeting] = nil
        summaryCache[meeting] = nil
        let folder = library.folder(meeting)
        let reset = step == .transcript ? PipelineStep.allCases : [step]
        for target in reset {
            folder.remove(target)
            try? index().clearSearch(meeting, kind: target == .transcript ? "transcript" : "summary")
            if target == .summary { try? index().clearSuggestions(meeting) }
            try? index().setJob(JobRow(meeting: meeting, step: target, status: .pending, attempts: 0, lastError: nil))
        }
        changed()
        await process(meeting)
    }

    public func resumePending() async {
        resetInterrupted()
        let due = (try? index().dueJobs(at: Date())) ?? []
        for meeting in Set(due.map(\.meeting)).sorted(by: { $0.rawValue < $1.rawValue }) {
            await process(meeting)
        }
        scheduleWake()
    }

    public func discard(_ meeting: MeetingID) async throws -> URL? {
        if (try? index().meeting(meeting))?.state == .recording {
            throw MeetingsError.storage("Stop the recording first")
        }
        deleted.insert(meeting)
        transcriptCache[meeting] = nil
        summaryCache[meeting] = nil
        work[meeting]?.cancel()
        let folder = library.folder(meeting).url
        var trashed: NSURL?
        if FileManager.default.fileExists(atPath: folder.path(percentEncoded: false)) {
            do {
                try FileManager.default.trashItem(at: folder, resultingItemURL: &trashed)
            } catch {
                throw MeetingsError.storage(error.localizedDescription)
            }
        }
        try index().remove(meeting)
        changed()
        return trashed as URL?
    }

    public func restore(_ meeting: MeetingID, from trashed: URL?) async throws {
        let files = FileManager.default
        let folder = library.folder(meeting)
        guard let trashed, files.fileExists(atPath: trashed.path(percentEncoded: false)) else {
            throw MeetingsError.storage("The meeting is no longer in the Trash")
        }
        guard !files.fileExists(atPath: folder.url.path(percentEncoded: false)) else {
            throw MeetingsError.storage("A meeting with the same name is already there")
        }
        do {
            try files.moveItem(at: trashed, to: folder.url)
        } catch {
            throw MeetingsError.storage(error.localizedDescription)
        }
        try add(folder, to: index())
        for job in try index().jobs(meeting) where job.status != .done {
            var stopped = job
            stopped.status = .failed
            stopped.lastError = "Stopped when the meeting was deleted"
            stopped.nextRetry = nil
            try index().setJob(stopped)
        }
        deleted.remove(meeting)
        changed()
    }

    func scheduleWake() {
        wake?.cancel()
        guard let next = try? index().nextRetry() else { return }
        let delay = max(1, next.timeIntervalSinceNow)
        wake = Task { [weak self] in
            try? await Task.sleep(for: .seconds(delay))
            guard !Task.isCancelled else { return }
            await self?.resumePending()
        }
    }

    public func meetings() async throws -> [Meeting] {
        try index().meetings()
    }

    public func meeting(_ id: MeetingID) async throws -> MeetingDetail {
        guard let meeting = try index().meeting(id) else { throw MeetingsError.meetingNotFound(id) }
        let folder = library.folder(id)
        let summary = try cachedSummary(for: id, in: folder)
        return MeetingDetail(
            meeting: meeting,
            summary: summary.map { MeetingSummary(points: $0.points) },
            transcript: try cachedTranscript(for: id, in: folder),
            suggestions: summary?.suggestions.map(\.suggestion) ?? [],
            cost: await ledger?.cost(of: id)
        )
    }

    public func setSuggestionState(_ state: SuggestionState, of suggestion: SuggestionID, in meeting: MeetingID) async throws {
        let folder = library.folder(meeting)
        guard var summary = try folder.readSummary(),
              let position = summary.suggestions.firstIndex(where: { $0.id == suggestion }) else {
            throw MeetingsError.suggestionNotFound(suggestion)
        }
        summary.suggestions[position].state = state
        try folder.write(summary)
        summaryCache[meeting] = nil
        try index().replaceSuggestions(meeting, with: summary.suggestions)
        changed()
    }

    public func renameSpeaker(_ name: String, to newName: String, in meeting: MeetingID) async throws {
        let folder = library.folder(meeting)
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, var transcript = try folder.readTranscript() else { throw MeetingsError.missingTranscript }
        for index in transcript.speakers.indices where transcript.speakers[index].name == name {
            transcript.speakers[index].name = trimmed
        }
        try folder.write(transcript)
        transcriptCache[meeting] = nil
        changed()
    }

    public func search(_ text: String) async throws -> [MeetingSearchHit] {
        guard let match = SearchQuery.match(text) else { return [] }
        let rawHits = try index().search(match, limit: 50)
        let meetings = try index().meetings(ids: rawHits.map(\.0))
        return rawHits.compactMap { id, sentence in
            meetings[id].map { MeetingSearchHit(meeting: $0, sentence: sentence) }
        }
    }

    func changed() {
        broadcaster.send(())
    }

    func record(_ report: StepReport, for meeting: MeetingID) {
        reports[meeting, default: []].append(report)
        stepBroadcaster.send(report.published(for: meeting))
    }

    func index() throws(MeetingsError) -> MeetingIndex {
        if let openedIndex { return openedIndex }
        let opened = try MeetingIndex(url: library.databaseURL)
        openedIndex = opened
        if try opened.isEmpty(), !library.folders().isEmpty {
            try rebuild(opened)
        }
        return opened
    }

    private func pendingSteps(_ folder: MeetingFolder) throws(MeetingsError) -> [PipelineStep] {
        var steps: [PipelineStep] = []
        if !FileManager.default.fileExists(atPath: folder.transcriptURL.path) { steps.append(.transcript) }
        if !FileManager.default.fileExists(atPath: folder.summaryURL.path) { steps.append(.summary) }
        return steps
    }

    private func resetInterrupted() {
        let interrupted = ((try? index().runningJobs()) ?? []).filter { !running.contains($0.meeting) }
        for job in interrupted {
            var reset = job
            if job.attempts >= maximumAttempts {
                reset.status = .failed
                reset.lastError = "Stopped when Deck quit"
            } else {
                reset.status = .pending
            }
            reset.nextRetry = nil
            try? index().setJob(reset)
        }
        if !interrupted.isEmpty { changed() }
    }

    private func stopped(_ step: PipelineStep, in jobs: [JobRow]) -> Bool {
        guard let job = jobs.first(where: { $0.step == step }) else { return false }
        return job.status == .failed && (job.nextRetry.map { $0 > Date() } ?? true)
    }

    private func attempts(_ step: PipelineStep, in jobs: [JobRow]) -> Int {
        jobs.first { $0.step == step }?.attempts ?? 0
    }
}
