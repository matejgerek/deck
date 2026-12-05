import DeckCore
import Foundation

public actor FixtureRecorder: Recorder {
    private let failure: FixtureFailure
    private let statusBroadcaster = Broadcaster<RecordingStatus>()
    private let micBroadcaster = Broadcaster<Bool>()
    private var ticker: Task<Void, Never>?

    init(failure: FixtureFailure) {
        self.failure = failure
    }

    public nonisolated var status: AsyncStream<RecordingStatus> { statusBroadcaster.stream() }
    public nonisolated var micActivity: AsyncStream<Bool> { micBroadcaster.stream() }

    public var health: Health {
        switch failure {
        case .none: .ok
        case .unavailable: .unavailable(reason: "Microphone access hasn't been granted", fix: HealthFix(title: "Allow microphone access"))
        case .failing: .degraded(reason: "Simulated failure")
        }
    }

    public func start(into folder: URL) async throws {
        guard failure == .none else { throw FixtureError.simulatedFailure }
        ticker?.cancel()
        let broadcaster = statusBroadcaster
        ticker = Task {
            var elapsed = 0
            while !Task.isCancelled {
                let wave = (sin(Double(elapsed)) + 1) / 2
                broadcaster.send(RecordingStatus(isRecording: true, elapsed: .seconds(elapsed), micLevel: wave, systemLevel: 1 - wave))
                try? await Task.sleep(for: .seconds(1))
                elapsed += 1
            }
        }
    }

    public func stop() async throws {
        ticker?.cancel()
        ticker = nil
        statusBroadcaster.send(.idle)
    }
}
