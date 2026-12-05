import Foundation

public enum PermissionState: String, Sendable, Hashable {
    case granted
    case denied
    case undetermined
    case unknown

    public var title: String {
        switch self {
        case .granted: "Granted"
        case .denied: "Blocked"
        case .undetermined: "Not yet"
        case .unknown: "Unknown"
        }
    }
}
