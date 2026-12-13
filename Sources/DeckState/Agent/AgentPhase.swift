import Foundation

public enum AgentPhase: Hashable, Sendable {
    case idle
    case listening(String)
    case thinking(String)
    case working(String, action: String)
    case done(AgentSummary)
    case failed(String, undoable: Bool)

    public var isBusy: Bool {
        switch self {
        case .listening, .thinking, .working: true
        case .idle, .done, .failed: false
        }
    }
}
