import Foundation

protocol Extractor: Sendable {
    var name: String { get }
    var isReady: Bool { get }
    func extract(_ input: ExtractionInput) async throws(MeetingsError) -> Extraction
}
