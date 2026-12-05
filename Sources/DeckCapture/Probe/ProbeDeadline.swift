import Foundation
import Synchronization

final class ProbeDeadline<Value: Sendable>: Sendable {
    private let continuation: Mutex<CheckedContinuation<Value?, Never>?>

    private init(_ continuation: CheckedContinuation<Value?, Never>) {
        self.continuation = Mutex(continuation)
    }

    static func run(seconds: Int, _ work: @escaping @Sendable () async -> Value) async -> Value? {
        await withCheckedContinuation { continuation in
            let deadline = ProbeDeadline(continuation)
            Task { deadline.resume(await work()) }
            Task {
                try? await Task.sleep(for: .seconds(seconds))
                deadline.resume(nil)
            }
        }
    }

    private func resume(_ value: Value?) {
        continuation.withLock { pending in
            pending?.resume(returning: value)
            pending = nil
        }
    }
}
