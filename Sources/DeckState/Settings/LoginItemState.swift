import Foundation

public enum LoginItemState: Sendable, Hashable {
    case enabled
    case disabled
    case needsApproval
    case developmentBuild
}
