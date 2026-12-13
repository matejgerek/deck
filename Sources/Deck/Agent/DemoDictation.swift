import DeckCore
import Foundation

actor DemoDictation: Dictation {
    private let sentence: String
    private var feeder: Task<Void, Never>?
    private var continuation: AsyncStream<String>.Continuation?

    init(sentence: String) {
        self.sentence = sentence
    }

    func start(locale: Locale) async throws(DictationError) -> AsyncStream<String> {
        let (stream, continuation) = AsyncStream.makeStream(of: String.self)
        let words = sentence.split(separator: " ")
        self.continuation = continuation
        feeder = Task {
            for count in 1 ... words.count {
                try? await Task.sleep(for: Self.wordPace)
                guard !Task.isCancelled else { return }
                continuation.yield(words.prefix(count).joined(separator: " "))
            }
        }
        return stream
    }

    func finish() async throws(DictationError) -> String {
        stop()
        return sentence
    }

    func cancel() async {
        stop()
    }

    private func stop() {
        feeder?.cancel()
        continuation?.finish()
        feeder = nil
        continuation = nil
    }

    private static let wordPace: Duration = .milliseconds(140)
}
