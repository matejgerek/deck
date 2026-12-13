import Observation

// Tracks by hand instead of iterating Observations: the release machine's compiler builds that loop into a launch crash.
@MainActor
final class Watcher<Value: Sendable> {
    private let read: @MainActor @Sendable () -> Value
    private let perform: @MainActor (Value) -> Void

    init(read: @escaping @MainActor @Sendable () -> Value, perform: @escaping @MainActor (Value) -> Void) {
        self.read = read
        self.perform = perform
    }

    func start() {
        Task { @MainActor in self.track() }
    }

    private func track() {
        let value = withObservationTracking(read) {
            Task { @MainActor in self.track() }
        }
        perform(value)
    }
}
