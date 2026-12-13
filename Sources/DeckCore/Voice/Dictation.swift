import Foundation

public protocol Dictation: Sendable {
    func start(locale: Locale) async throws(DictationError) -> AsyncStream<String>
    func finish() async throws(DictationError) -> String
    func cancel() async
}
