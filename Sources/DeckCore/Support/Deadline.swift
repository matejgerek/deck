import Foundation

public enum Deadline {
    public static func run<Value: Sendable>(
        within limit: Duration,
        orThrow timeout: @escaping @Sendable () -> any Error,
        _ operation: @escaping @Sendable () async throws -> Value
    ) async throws -> Value {
        // The stream's first terminal event wins and later ones are dropped, so the caller is resumed
        // exactly once even when the operation ignores cancellation and never returns.
        let (outcome, settle) = AsyncThrowingStream<Value, any Error>.makeStream(bufferingPolicy: .bufferingOldest(1))
        let work = Task {
            do {
                settle.yield(try await operation())
                settle.finish()
            } catch {
                settle.finish(throwing: error)
            }
        }
        let timer = Task {
            do {
                try await Task.sleep(for: limit)
            } catch {
                return
            }
            settle.finish(throwing: timeout())
        }
        defer {
            work.cancel()
            timer.cancel()
        }
        return try await withTaskCancellationHandler {
            for try await value in outcome { return value }
            throw CancellationError()
        } onCancel: {
            settle.finish(throwing: CancellationError())
        }
    }
}
