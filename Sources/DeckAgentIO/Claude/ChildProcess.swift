import Darwin
import Foundation
import Synchronization

final class ChildProcess: Sendable {
    private struct State {
        var pid: Int32?
        var exited = false
    }

    private let state = Mutex(State())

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

    private func signal(_ value: Int32) -> Bool {
        state.withLock { state in
            guard let pid = state.pid, !state.exited else { return false }
            kill(pid, value)
            return true
        }
    }
}
