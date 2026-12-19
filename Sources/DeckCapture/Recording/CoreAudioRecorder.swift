import DeckCore
import Foundation

public actor CoreAudioRecorder: Recorder {
    private nonisolated let statusBroadcaster = Broadcaster(initial: RecordingStatus.idle)
    private nonisolated let activityMonitor = MicActivityMonitor()
    private var session: CaptureSession?
    private var stopping: CaptureSession?
    private var isStopping = false
    private var reportedWriteFailure = false
    private var systemFailure: CaptureError?
    private var systemStayedSilent = false
    private let tuning: CaptureTuning
    private(set) var lastProblems: [CaptureError] = []
    private(set) var lastSources: [String: String] = [:]
    private(set) var lastMicrophoneWatch = MicrophoneWatchReport()

    public init() {
        tuning = .standard
    }

    init(tuning: CaptureTuning) {
        self.tuning = tuning
    }

    public nonisolated var status: AsyncStream<RecordingStatus> { statusBroadcaster.stream() }

    public nonisolated var micActivity: AsyncStream<Bool> {
        activityMonitor.start()
        return activityMonitor.broadcaster.stream()
    }

    public var health: Health {
        CapturePermissions.health(systemFailure: systemFailure, systemStayedSilent: systemStayedSilent)
    }

    public func start(into folder: URL) async throws {
        guard session == nil, !isStopping else { throw CaptureError.alreadyRecording }
        if let unstopped = stopping {
            // A stop failed and was dismissed instead of retried: try once more, then let it go.
            stopping = nil
            _ = try? await unstopped.stop()
            guard session == nil, !isStopping else { throw CaptureError.alreadyRecording }
        }
        reportedWriteFailure = false
        let session = CaptureSession(status: statusBroadcaster, tuning: tuning)
        self.session = session
        do {
            try await session.start(into: folder)
        } catch {
            if self.session === session { self.session = nil }
            remember(session)
            throw error
        }
        remember(session)
    }

    @discardableResult
    func stopRecording() async throws(CaptureError) -> CaptureSummary {
        guard let session = stopping ?? session else { throw .notRecording }
        guard !isStopping else { throw .notRecording }
        stopping = session
        self.session = nil
        isStopping = true
        defer { isStopping = false }
        let summary: CaptureSummary
        do {
            summary = try await session.stop()
        } catch {
            if case .notRecording = error, stopping === session { stopping = nil }
            remember(session)
            throw error
        }
        stopping = nil
        remember(session)
        systemStayedSilent = lastSources[CaptureSource.system.rawValue] == "processTap"
            && !summary.systemHeardSound
            && summary.journal.segments.reduce(0) { $0 + $1.duration } > 20
        if let failure = summary.writeFailure { lastProblems.append(failure) }
        return summary
    }

    public func stop() async throws {
        // Capture has already ended when a write failure is reported, so a retry accepts the audio that was saved.
        if reportedWriteFailure {
            reportedWriteFailure = false
            return
        }
        if let failure = try await stopRecording().writeFailure {
            reportedWriteFailure = true
            throw failure
        }
    }

    public static func recover(in folder: URL) throws(CaptureError) -> RecordingJournal? {
        try RecordingRecovery.recover(in: folder)
    }

    private func remember(_ session: CaptureSession) {
        lastProblems = session.problems
        lastSources = session.sources
        lastMicrophoneWatch = session.microphoneWatch
        systemFailure = lastSources[CaptureSource.system.rawValue] == "failed"
            ? lastProblems.last { if case .systemAudioUnavailable = $0 { true } else { false } }
            : nil
    }
}
