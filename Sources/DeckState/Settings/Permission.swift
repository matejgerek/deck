import Foundation

public struct Permission: Hashable, Sendable, Identifiable {
    public var kind: PermissionKind
    public var state: PermissionState
    public var detail: String?

    public init(kind: PermissionKind, state: PermissionState, detail: String? = nil) {
        self.kind = kind
        self.state = state
        self.detail = detail
    }

    public var id: PermissionKind { kind }
}
