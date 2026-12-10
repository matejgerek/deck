import DeckCore
import Foundation

public actor CoreAudioRecorder: Recorder {
    private nonisolated let statusBroadcaster = Broadcaster(initial: RecordingStatus.idle)
    private nonisolated let activityMonitor = MicActivityMonitor()
    private var session: CaptureSession?
    private var stopping: CaptureSession?
    private var systemFailure: CaptureError?
    private var systemStayedSilent = false
    private(set) var lastProblems: [CaptureError] = []
    private(set) var lastSources: [String: String] = [:]

    public init() {}

    public nonisolated var status: AsyncStream<RecordingStatus> { statusBroadcaster.stream() }

    public nonisolated var micActivity: AsyncStream<Bool> {
        activityMonitor.start()
        return activityMonitor.broadcaster.stream()
    }

    public var health: Health {
        CapturePermissions.health(systemFailure: systemFailure, systemStayedSilent: systemStayedSilent)
    }

    public func start(into folder: URL) async throws {
        guard session == nil, stopping == nil else { throw CaptureError.alreadyRecording }
        let session = CaptureSession(status: statusBroadcaster)
        self.session = session
        do {
            try await session.start(into: folder)
        } catch {
            self.session = nil
            remember(session)
            throw error
        }
        remember(session)
    }

    @discardableResult
    func stopRecording() async throws(CaptureError) -> RecordingJournal {
        guard let session = stopping ?? session else { throw .notRecording }
        stopping = session
        self.session = nil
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
        return summary.journal
    }

    public func stop() async throws {
        try await stopRecording()
    }

    public static func recover(in folder: URL) throws(CaptureError) -> RecordingJournal? {
        try RecordingRecovery.recover(in: folder)
    }

    private func remember(_ session: CaptureSession) {
        lastProblems = session.problems
        lastSources = session.sources
        systemFailure = lastSources[CaptureSource.system.rawValue] == "failed"
            ? lastProblems.last { if case .systemAudioUnavailable = $0 { true } else { false } }
            : nil
    }
}
