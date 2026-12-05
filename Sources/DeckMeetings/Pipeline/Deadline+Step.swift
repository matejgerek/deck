import DeckCore
import Foundation

extension Deadline {
    static func run<Value: Sendable>(
        seconds: Double,
        step: PipelineStep,
        _ body: @escaping @Sendable () async throws -> Value
    ) async throws -> Value {
        try await run(within: .seconds(seconds), orThrow: { MeetingsError.timedOut(step) }, body)
    }
}
