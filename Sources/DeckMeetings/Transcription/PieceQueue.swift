import Foundation

struct PieceQueue: Sendable {
    static let concurrentPieces = 3

    var width = concurrentPieces

    func map<Input: Sendable, Output: Sendable>(
        _ inputs: [Input],
        _ work: @escaping @Sendable (Input) async throws(MeetingsError) -> Output
    ) async throws(MeetingsError) -> [Output] {
        let width = max(1, width)
        let results = await withTaskGroup(of: (Int, Result<Output, MeetingsError>).self) { group in
            var results = [Result<Output, MeetingsError>?](repeating: nil, count: inputs.count)
            var next = 0
            while next < min(width, inputs.count) {
                let index = next
                let input = inputs[index]
                group.addTask { await (index, Self.result { () async throws(MeetingsError) -> Output in try await work(input) }) }
                next += 1
            }
            while let (index, result) = await group.next() {
                results[index] = result
                if case .failure = result {
                    group.cancelAll()
                    break
                }
                guard next < inputs.count else { continue }
                let queued = next
                let input = inputs[queued]
                group.addTask { await (queued, Self.result { () async throws(MeetingsError) -> Output in try await work(input) }) }
                next += 1
            }
            return results
        }
        for case let .failure(error)? in results { throw error }
        let outputs = results.compactMap { try? $0?.get() }
        guard outputs.count == inputs.count else { throw .timedOut(.transcript) }
        return outputs
    }

    private static func result<Output>(
        _ work: () async throws(MeetingsError) -> Output
    ) async -> Result<Output, MeetingsError> {
        do throws(MeetingsError) {
            return .success(try await work())
        } catch {
            return .failure(error)
        }
    }
}
