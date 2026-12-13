import DeckCore
import Foundation

extension MeetingState {
    var activityName: String {
        switch self {
        case .recording: "recording"
        case .queued: "queued"
        case .processing: "processing"
        case .ready: "ready"
        case .failed: "failed"
        }
    }
}
