import Observation

@MainActor
enum Watch {
    static func changes<Value: Equatable>(
        of read: @escaping @MainActor @Sendable () -> Value,
        perform: @escaping @MainActor @Sendable (Value) -> Void
    ) {
        let value = withObservationTracking(read) {
            Task { @MainActor in
                changes(of: read, perform: perform)
            }
        }
        perform(value)
    }
}
