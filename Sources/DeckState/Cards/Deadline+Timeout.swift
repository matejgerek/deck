import DeckCore
import Foundation

extension Deadline {
    static func run<Value: Sendable>(
        within limit: Duration,
        _ operation: @escaping @Sendable () async throws -> Value
    ) async throws -> Value {
        try await run(within: limit, orThrow: { TimeoutError(limit: limit) }, operation)
    }
}
