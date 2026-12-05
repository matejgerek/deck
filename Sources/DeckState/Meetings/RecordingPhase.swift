import DeckCore
import Foundation

public enum RecordingPhase: Hashable, Sendable {
    case idle
    case prompt(CalendarEvent)
    case recording(RecordingSession)
    case processing(RecordingSession, PipelineStep)
    case ready(RecordingSession, suggestions: Int)
    case failed(RecordingSession, RecordingFailure)

    public var session: RecordingSession? {
        switch self {
        case .idle, .prompt: nil
        case let .recording(session), let .processing(session, _), let .ready(session, _), let .failed(session, _): session
        }
    }
}
