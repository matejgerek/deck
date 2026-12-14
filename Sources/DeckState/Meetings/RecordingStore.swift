import DeckCore
import Foundation
import Observation

@MainActor
@Observable
public final class RecordingStore {
    public internal(set) var phase: RecordingPhase = .idle
    public internal(set) var status: RecordingStatus = .idle
    public internal(set) var levels: [Double]
    public internal(set) var health: Health = .ok

    let recorder: any Recorder
    let pipeline: any MeetingPipeline
    let focus: FocusModel
    let timeout: Duration
    let startTimeout: Duration
    private let currentMeeting: @MainActor () -> CalendarEvent?
    let now: @Sendable () -> Date
    @ObservationIgnored private var watches: [Task<Void, Never>] = []
    @ObservationIgnored var starting: Task<Void, Never>?
    @ObservationIgnored var lateStart: (session: RecordingSession, task: Task<Void, any Error>)?
    @ObservationIgnored var promptExpiry: Task<Void, Never>?
    @ObservationIgnored var promptedAt: Date?
    @ObservationIgnored var startVia: String?
    @ObservationIgnored var startRequested: Date?
    @ObservationIgnored var stopVia: String?
    @ObservationIgnored var stoppedAt: Date?
    var isStopping = false
    let activity: ActivityTracker

    public init(
        recorder: any Recorder,
        pipeline: any MeetingPipeline,
        focus: FocusModel,
        timeout: Duration = .seconds(5),
        startTimeout: Duration = .seconds(30),
        levelCount: Int = 18,
        currentMeeting: @escaping @MainActor () -> CalendarEvent? = { nil },
        now: @escaping @Sendable () -> Date = { Date() },
        activity: ActivityTracker = ActivityTracker()
    ) {
        self.recorder = recorder
        self.pipeline = pipeline
        self.focus = focus
        self.timeout = timeout
        self.startTimeout = startTimeout
        self.levels = Array(repeating: 0, count: levelCount)
        self.currentMeeting = currentMeeting
        self.now = now
        self.activity = activity
        focus.onSummon { [weak self] in self?.restorePromptFocus() }
    }

    public var warning: RecordingWarning? {
        Self.warningOrder.first { status.warnings.contains($0) }
    }

    private static let warningOrder: [RecordingWarning] = [
        .writeFailed, .microphoneUnavailable, .lowDiskSpace, .micSilent,
        .systemAudioUnavailable, .systemAudioSilent, .inputDeviceChanged,
    ]

    public var isRecording: Bool {
        if case .recording = phase { return true }
        return false
    }

    public var isBusy: Bool {
        switch phase {
        case .recording, .processing: true
        case .idle, .prompt, .ready, .failed: false
        }
    }

    public var canRecord: Bool {
        switch phase {
        case .idle, .prompt, .ready: true
        case let .failed(_, failure): failure != .stop
        case .processing: !isStopping
        case .recording: false
        }
    }

    public var readyMeeting: MeetingID? {
        if case let .ready(session, _) = phase { return session.meeting }
        return nil
    }

    public func start() {
        guard watches.isEmpty else { return }
        let statuses = recorder.status
        let changes = pipeline.changes
        let reports = pipeline.stepReports
        let recorder = recorder
        watches = [
            Task { [weak self] in
                for await report in reports {
                    self?.logStep(report)
                }
            },
            Task { [weak self] in
                self?.health = await recorder.health
                for await status in statuses {
                    self?.receive(status)
                }
            },
            Task { [weak self] in
                for await _ in changes {
                    await self?.track()
                }
            },
        ]
    }

    public func prompt(for event: CalendarEvent, trigger: String = "schedule") {
        switch phase {
        case .idle, .ready: break
        case let .failed(_, failure) where failure != .stop: break
        case .prompt, .recording, .processing, .failed: return
        }
        phase = .prompt(event)
        logPrompted(event, trigger: trigger)
        if focus.layer != .recordingPrompt {
            focus.push(.recordingPrompt)
        }
        promptExpiry?.cancel()
        let wait = max(0, event.end.timeIntervalSince(now()))
        promptExpiry = Task { [weak self] in
            try? await Task.sleep(for: .seconds(wait))
            guard !Task.isCancelled else { return }
            self?.expirePrompt(event.id)
        }
    }

    public func record() {
        switch phase {
        case let .prompt(event):
            closePrompt("recorded")
            begin(session(for: event), via: "prompt")
        case .idle, .ready:
            begin(currentMeeting().map(session(for:)) ?? RecordingSession(title: "Ad-hoc call", started: now()))
        case let .failed(_, failure):
            guard failure != .stop else { return }
            begin(currentMeeting().map(session(for:)) ?? RecordingSession(title: "Ad-hoc call", started: now()))
        case .processing:
            guard !isStopping else { return }
            begin(currentMeeting().map(session(for:)) ?? RecordingSession(title: "Ad-hoc call", started: now()))
        case .recording:
            return
        }
    }

    public func toggle() {
        if isRecording {
            stop()
        } else {
            record()
        }
    }

    public func stop(via: String? = nil) {
        guard case var .recording(session) = phase else { return }
        stopVia = via ?? ActivityOrigin.current?.source.rawValue ?? "key"
        stoppedAt = now()
        session.length = status.elapsed
        phase = .processing(session, .transcript)
        isStopping = true
        let starting = starting
        Task { [weak self] in
            await starting?.value
            guard let self else { return }
            guard case let .processing(live, _) = phase else {
                isStopping = false
                return
            }
            var current = session
            if current.meeting == nil { current.meeting = live.meeting }
            await finish(current)
        }
    }

    public func retry() {
        guard case let .failed(session, failure) = phase else { return }
        switch failure {
        case .start:
            var fresh = session
            fresh.meeting = nil
            fresh.started = now()
            begin(fresh, via: ActivityOrigin.current?.source.rawValue)
        case .stop:
            phase = .processing(session, .transcript)
            isStopping = true
            Task { [weak self] in await self?.finish(session) }
        case let .processing(step, _):
            guard let meeting = session.meeting else { return }
            phase = .processing(session, step)
            activity.log("pipeline.retried", target: .meeting(meeting), p: ["step": .string(step.rawValue), "via": "manual"])
            let pipeline = pipeline
            Task { [weak self] in
                await pipeline.retry(step, of: meeting)
                await self?.track()
            }
        }
    }

    public func acknowledge() {
        switch phase {
        case .ready: phase = .idle
        case let .failed(_, failure) where failure != .stop: phase = .idle
        case .idle, .prompt, .recording, .processing, .failed: return
        }
    }

    func session(for event: CalendarEvent) -> RecordingSession {
        RecordingSession(
            title: event.title,
            event: event.id,
            people: event.attendees.filter { !$0.isMe }.map(\.name),
            started: now()
        )
    }

    func begin(_ session: RecordingSession, via: String? = nil) {
        if let lateStart {
            rejoin(lateStart.session, waitingFor: lateStart.task)
            return
        }
        startVia = via ?? ActivityOrigin.current?.source.rawValue ?? "key"
        startRequested = now()
        phase = .recording(session)
        status = RecordingStatus(isRecording: true)
        levels = levels.map { _ in 0 }
        let pipeline = pipeline
        let timeout = timeout
        let draft = MeetingDraft(title: session.title, start: session.started, event: session.event, people: session.people)
        starting = Task { [weak self] in
            let meeting: Meeting
            do {
                meeting = try await Deadline.run(within: timeout) { try await pipeline.newMeeting(draft) }
            } catch {
                await self?.startFailed(error)
                return
            }
            guard let self else { return }
            guard case .recording = phase else {
                discardEmpty(meeting.id)
                return
            }
            attach(meeting.id)
            var started = session
            started.meeting = meeting.id
            await startRecorder(started, into: meeting.audioFolder)
        }
    }

    func attach(_ meeting: MeetingID) {
        switch phase {
        case var .recording(session):
            session.meeting = meeting
            phase = .recording(session)
        case .processing(var session, let step):
            session.meeting = meeting
            phase = .processing(session, step)
        case .idle, .prompt, .ready, .failed:
            return
        }
    }

    func failStart(_ error: any Error, health: Health) {
        guard let session = phase.session else { return }
        let reason: String
        if case let .unavailable(why, _) = health {
            reason = why
        } else {
            reason = error is TimeoutError ? "Recording took too long to start" : "Couldn't start recording"
        }
        phase = .failed(session, .start(reason: reason))
        status = .idle
    }

    private func finish(_ session: RecordingSession) async {
        defer { isStopping = false }
        guard let meeting = session.meeting else {
            if case .processing = phase { phase = .idle }
            status = .idle
            return
        }
        let recorder = recorder
        do {
            try await Deadline.run(within: timeout) { try await recorder.stop() }
            logStopped(session, error: nil)
        } catch {
            StateLog.state.error("Recording didn't stop: \(String(describing: error), privacy: .public)")
            logStopped(session, error: error)
            if phase.session?.meeting == meeting { phase = .failed(session, .stop) }
            return
        }
        status = .idle
        isStopping = false
        await pipeline.process(meeting)
        await track()
    }
}
