import Foundation
import Synchronization

final class ProcessBox: @unchecked Sendable {
    private static let grace: TimeInterval = 2

    private let process: Process
    private let stopped = Mutex(false)

    init(_ process: Process) {
        self.process = process
    }

    func launch() throws {
        try stopped.withLock { stopped in
            guard !stopped else { throw CancellationError() }
            try process.run()
        }
    }

    func terminate() {
        stopped.withLock { stopped in
            guard !stopped else { return }
            stopped = true
            guard process.isRunning else { return }
            process.terminate()
            DispatchQueue.global().asyncAfter(deadline: .now() + Self.grace) { self.kill() }
        }
    }

    private func kill() {
        stopped.withLock { _ in
            guard process.isRunning else { return }
            _ = Darwin.kill(process.processIdentifier, SIGKILL)
        }
    }
}
