import DeckCore
import Foundation

struct InertDictation: Dictation {
    func start(locale: Locale) async throws(DictationError) -> AsyncStream<String> {
        throw .unavailable
    }

    func finish() async throws(DictationError) -> String {
        throw .unavailable
    }

    func cancel() async {}
}
