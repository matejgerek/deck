import Foundation

public enum IntentOutcome: Hashable, Sendable {
    case ok(String)
    case refused(String)

    public var line: String {
        switch self {
        case let .ok(line), let .refused(line): line
        }
    }

    public var isOK: Bool {
        if case .ok = self { return true }
        return false
    }
}
