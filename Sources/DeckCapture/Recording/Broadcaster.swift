import Foundation
import Synchronization

final class Broadcaster<Value: Sendable>: Sendable {
    private struct State {
        var latest: Value
        var continuations: [UUID: AsyncStream<Value>.Continuation] = [:]
    }

    private let state: Mutex<State>

    init(initial: Value) {
        state = Mutex(State(latest: initial))
    }

    var latest: Value { state.withLock { $0.latest } }

    func stream() -> AsyncStream<Value> {
        let (stream, continuation) = AsyncStream.makeStream(of: Value.self, bufferingPolicy: .bufferingNewest(8))
        let id = UUID()
        let latest = state.withLock { state in
            state.continuations[id] = continuation
            return state.latest
        }
        continuation.onTermination = { [weak self] _ in
            self?.state.withLock { _ = $0.continuations.removeValue(forKey: id) }
        }
        continuation.yield(latest)
        return stream
    }

    func yield(_ value: Value) {
        let continuations = state.withLock { state in
            state.latest = value
            return Array(state.continuations.values)
        }
        for continuation in continuations { continuation.yield(value) }
    }
}
