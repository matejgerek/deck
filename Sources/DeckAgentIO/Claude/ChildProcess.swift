import Darwin
import Foundation
import Synchronization

final class ChildProcess: Sendable {
    private struct State {
        var pid: Int32?
        var exited = false
    }

    private static let poll: TimeInterval = 0.02

    private let state = Mutex(State())

    var hasExited: Bool {
        state.withLock { $0.exited }
    }

    func launched(pid: Int32) {
        state.withLock { $0.pid = pid }
    }

    func markExited() {
        state.withLock { $0.exited = true }
    }

    func terminate(grace: Duration) {
        guard signal(SIGTERM) else { return }
        Task { [self] in
            try? await Task.sleep(for: grace)
            _ = signal(SIGKILL)
        }
    }

    func terminateBlocking(grace: Duration) {
        guard signal(SIGTERM) else { return }
        let deadline = ContinuousClock.now + grace
        while ContinuousClock.now < deadline, !state.withLock({ $0.exited }) {
            Thread.sleep(forTimeInterval: Self.poll)
        }
        _ = signal(SIGKILL)
    }

    private func signal(_ value: Int32) -> Bool {
        state.withLock { state in
            guard let pid = state.pid, !state.exited else { return false }
            kill(pid, value)
            return true
        }
    }
}
