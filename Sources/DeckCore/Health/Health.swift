import Foundation

public enum Health: Hashable, Sendable, Codable {
    case ok
    case degraded(reason: String)
    case unavailable(reason: String, fix: HealthFix?)
}
