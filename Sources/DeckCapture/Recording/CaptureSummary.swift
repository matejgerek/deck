import DeckCore
import Foundation

struct CaptureSummary: Sendable {
    var journal: RecordingJournal
    var systemHeardSound: Bool
    var writeFailure: CaptureError?
}
