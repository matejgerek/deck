import DeckCore
import Foundation

struct AgentListening {
    let id: Int
    let started: Date
    let opened: Task<Result<AsyncStream<String>, DictationError>, Never>
    var partials: Task<Void, Never>?
    var limit: Task<Void, Never>?
    var isReleased = false

    func stop() {
        partials?.cancel()
        limit?.cancel()
    }
}
