import DeckCore
import Foundation

@MainActor
final class WriteQueue<ID: Hashable & Sendable> {
    private var last: [ID: (token: UUID, finished: Task<Void, Never>)] = [:]

    func isBusy(_ id: ID) -> Bool { last[id] != nil }

    func add<Value: Sendable>(
        for id: ID,
        within limit: Duration,
        _ write: @escaping @Sendable () async throws -> Value
    ) -> Task<Value, any Error> {
        let earlier = last[id]?.finished
        let token = UUID()
        let work = Task {
            await earlier?.value
            defer { if last[id]?.token == token { last[id] = nil } }
            return try await Deadline.run(within: limit, write)
        }
        last[id] = (token, Task { _ = await work.result })
        return work
    }
}
