import Foundation

public enum RefreshTrigger: String, Hashable, Sendable {
    case change
    case open
    case day
    case manual
}
