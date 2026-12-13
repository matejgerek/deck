import Foundation

public enum ActivityOutcome: String, Hashable, Sendable, Codable {
    case ok
    case failed
    case cancelled
    case timeout
    case pending
}
