import Observation

@MainActor
enum Watch {
    static func changes<Value: Sendable>(
        of read: @escaping @MainActor @Sendable () -> Value,
        perform: @escaping @MainActor (Value) -> Void
    ) {
        Watcher(read: read, perform: perform).start()
    }
}
