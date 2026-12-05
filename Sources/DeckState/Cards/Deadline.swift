import Foundation

enum Deadline {
    static func run<Value: Sendable>(
        within limit: Duration,
        _ operation: @escaping @Sendable () async throws -> Value
    ) async throws -> Value {
        try await withThrowingTaskGroup(of: Value.self) { group in
            group.addTask { try await operation() }
            group.addTask {
                try await Task.sleep(for: limit)
                throw TimeoutError(limit: limit)
            }
            defer { group.cancelAll() }
            guard let first = try await group.next() else { throw TimeoutError(limit: limit) }
            return first
        }
    }
}
