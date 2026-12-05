import Foundation

public enum Key: Hashable, Sendable {
    case character(Character)
    case enter
    case escape
    case tab
    case space
    case delete
    case up
    case down
    case left
    case right
}
