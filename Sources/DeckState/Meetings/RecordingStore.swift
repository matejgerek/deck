import DeckCore
import Foundation
import Observation

@MainActor
@Observable
public final class RecordingStore {
    public private(set) var phase: RecordingPhase = .idle
    public private(set) var status: RecordingStatus = .idle
    public private(set) var levels: [Double]
    public private(set) var health: Health = .ok

    private let recorder: any Recorder
    private let pipeline: any MeetingPipeline
    private let focus: FocusModel
    private let timeout: Duration
    private let currentMeeting: @MainActor () -> CalendarEvent?
    private let now: @Sendable () -> Date
    @ObservationIgnored private var watches: [Task<Void, Never>] = []
    @ObservationIgnored private var starting: Task<Void, Never>?
    @ObservationIgnored private var promptExpiry: Task<Void, Never>?

    public init(
        recorder: any Recorder,
        pipeline: any MeetingPipeline,
        focus: FocusModel,
        timeout: Duration = .seconds(5),
        levelCount: Int = 18,
        currentMeeting: @escaping @MainActor () -> CalendarEvent? = { nil },
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.recorder = recorder
        self.pipeline = pipeline
        self.focus = focus
        self.timeout = timeout
        self.levels = Array(repeating: 0, count: levelCount)
        self.currentMeeting = currentMeeting
        self.now = now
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
        case .idle, .prompt, .ready, .failed: true
        case .recording, .processing: false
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
        let recorder = recorder
        watches = [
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

    public func prompt(for event: CalendarEvent) {
        switch phase {
        case .idle, .ready, .failed: break
        case .prompt, .recording, .processing: return
        }
        phase = .prompt(event)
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
            leavePrompt()
            begin(session(for: event))
        case .idle, .ready, .failed:
            begin(currentMeeting().map(session(for:)) ?? RecordingSession(title: "Ad-hoc call", started: now()))
        case .recording, .processing:
            return
        }
    }

    public func resumeInterrupted(within window: Duration = .seconds(3 * 3_600)) async {
        guard case .idle = phase else { return }
        let pipeline = pipeline
        guard let meetings = try? await Deadline.run(within: timeout, { try await pipeline.meetings() }) else { return }
        let interrupted = meetings.filter { $0.state == .recording }.sorted { $0.start > $1.start }
        let limit = now().addingTimeInterval(-TimeInterval(window.components.seconds))
        let resumable = interrupted.first { $0.start > limit }
        for meeting in interrupted where meeting.id != resumable?.id {
            Task { await pipeline.process(meeting.id) }
        }
        guard let meeting = resumable else { return }
        let session = RecordingSession(
            title: meeting.title, event: meeting.event, people: meeting.people, meeting: meeting.id, started: meeting.start
        )
        phase = .recording(session)
        status = RecordingStatus(isRecording: true)
        let recorder = recorder
        let timeout = timeout
        starting = Task { [weak self] in
            do {
                try await Deadline.run(within: timeout) { try await recorder.start(into: meeting.audioFolder) }
            } catch {
                StateLog.state.error("Recording didn't resume: \(String(describing: error), privacy: .public)")
                Task { await pipeline.process(meeting.id) }
                let health = await recorder.health
                self?.health = health
                self?.failStart(error, health: health)
            }
        }
    }

    public func skipPrompt() {
        guard case .prompt = phase else { return }
        leavePrompt()
        phase = .idle
    }

    public func toggle() {
        if isRecording {
            stop()
        } else {
            record()
        }
    }

    public func stop() {
        guard case var .recording(session) = phase else { return }
        session.length = status.elapsed
        phase = .processing(session, .transcript)
        let starting = starting
        Task { [weak self] in
            await starting?.value
            await self?.finish()
        }
    }

    public func retry() {
        guard case let .failed(session, failure) = phase else { return }
        switch failure {
        case .start:
            var fresh = session
            fresh.meeting = nil
            fresh.started = now()
            begin(fresh)
        case .stop:
            phase = .processing(session, .transcript)
            Task { [weak self] in await self?.finish() }
        case let .processing(step, _):
            guard let meeting = session.meeting else { return }
            phase = .processing(session, step)
            let pipeline = pipeline
            Task { [weak self] in
                await pipeline.retry(step, of: meeting)
                await self?.track()
            }
        }
    }

    public func acknowledge() {
        switch phase {
        case .ready, .failed: phase = .idle
        case .idle, .prompt, .recording, .processing: return
        }
    }

    private func session(for event: CalendarEvent) -> RecordingSession {
        RecordingSession(
            title: event.title,
            event: event.id,
            people: event.attendees.filter { !$0.isMe }.map(\.name),
            started: now()
        )
    }

    private func begin(_ session: RecordingSession) {
        phase = .recording(session)
        status = RecordingStatus(isRecording: true)
        levels = levels.map { _ in 0 }
        let pipeline = pipeline
        let recorder = recorder
        let timeout = timeout
        let draft = MeetingDraft(title: session.title, start: session.started, event: session.event, people: session.people)
        starting = Task { [weak self] in
            do {
                let meeting = try await Deadline.run(within: timeout) { try await pipeline.newMeeting(draft) }
                self?.attach(meeting.id)
                try await Deadline.run(within: timeout) { try await recorder.start(into: meeting.audioFolder) }
            } catch {
                StateLog.state.error("Recording didn't start: \(String(describing: error), privacy: .public)")
                let health = await recorder.health
                self?.health = health
                self?.failStart(error, health: health)
            }
        }
    }

    private func attach(_ meeting: MeetingID) {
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

    private func failStart(_ error: any Error, health: Health) {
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

    private func finish() async {
        guard case let .processing(session, _) = phase, let meeting = session.meeting else { return }
        let recorder = recorder
        do {
            try await Deadline.run(within: timeout) { try await recorder.stop() }
        } catch {
            StateLog.state.error("Recording didn't stop: \(String(describing: error), privacy: .public)")
            phase = .failed(session, .stop)
            return
        }
        status = .idle
        await pipeline.process(meeting)
        await track()
    }

    private func track() async {
        guard let meeting = trackedMeeting else { return }
        let pipeline = pipeline
        guard let detail = try? await Deadline.run(within: timeout, { try await pipeline.meeting(meeting) }) else { return }
        guard trackedMeeting == meeting, let session = phase.session else { return }
        let pending = detail.suggestions.filter { $0.state == .pending }.count
        switch detail.meeting.state {
        case .recording:
            return
        case let .queued(step), let .processing(step):
            phase = .processing(session, step)
        case .ready:
            phase = .ready(session, suggestions: pending)
        case let .failed(step, reason):
            phase = .failed(session, .processing(step, reason: reason))
        }
    }

    private var trackedMeeting: MeetingID? {
        switch phase {
        case let .processing(session, _), let .ready(session, _), let .failed(session, .processing):
            session.meeting
        case .idle, .prompt, .recording, .failed:
            nil
        }
    }

    private func receive(_ status: RecordingStatus) {
        guard isRecording else { return }
        self.status = status
        guard status.isRecording, !levels.isEmpty else { return }
        levels.append(max(status.micLevel, status.systemLevel))
        levels.removeFirst()
    }

    private func leavePrompt() {
        promptExpiry?.cancel()
        promptExpiry = nil
        if focus.layer == .recordingPrompt {
            focus.backOut()
        }
    }

    private func expirePrompt(_ event: EventID) {
        guard case let .prompt(current) = phase, current.id == event else { return }
        skipPrompt()
    }
}
