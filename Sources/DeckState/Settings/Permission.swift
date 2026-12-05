import Foundation

public struct Permission: Hashable, Sendable, Identifiable {
    public var kind: PermissionKind
    public var state: PermissionState

    public init(kind: PermissionKind, state: PermissionState) {
        self.kind = kind
        self.state = state
    }

    public var id: PermissionKind { kind }
}
