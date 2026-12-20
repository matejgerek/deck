import DeckCore
import Foundation

extension TodayStore {
    // Blocks the main actor because the app exits once this returns; the writes must never need the main actor.
    public func flushGraceBlocking(timeout: TimeInterval) -> Bool {
        let provider = provider
        let writes = DispatchGroup()
        for (id, grace) in graceTasks {
            grace.cancel()
            if let intent = graceIntents[id] {
                var properties = intent.properties
                properties["undone_in_grace"] = false
                activity.log(
                    "todo.completed",
                    target: .todo(id),
                    outcome: .pending,
                    corr: intent.corr,
                    label: currentList?.item(id)?.todo.title,
                    origin: intent.origin,
                    p: properties
                )
            }
            writes.enter()
            Task.detached(priority: .userInitiated) {
                defer { writes.leave() }
                do {
                    try await provider.apply(.complete, to: id)
                } catch {
                    StateLog.state.error("Completing a to-do while quitting failed: \(String(describing: error), privacy: .public)")
                }
            }
        }
        graceTasks = [:]
        graceIntents = [:]
        return writes.wait(timeout: .now() + timeout) == .success
    }
}
