import Foundation

public enum Deadline {
    public static func run<Value: Sendable>(
        within limit: Duration,
        orThrow timeout: @escaping @Sendable () -> any Error,
        _ operation: @escaping @Sendable () async throws -> Value
    ) async throws -> Value {
        try await withThrowingTaskGroup(of: Value.self) { group in
            group.addTask { try await operation() }
            group.addTask {
                try await Task.sleep(for: limit)
                throw timeout()
            }
            defer { group.cancelAll() }
            guard let first = try await group.next() else { throw timeout() }
            return first
        }
    }
}
