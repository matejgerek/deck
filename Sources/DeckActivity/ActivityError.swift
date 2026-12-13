import Foundation

enum ActivityError: Error, Hashable, Sendable, CustomStringConvertible {
    case folderUnavailable(path: String, reason: String)
    case openFailed(path: String, code: Int32)
    case writeFailed(path: String, reason: String)

    var description: String {
        switch self {
        case let .folderUnavailable(path, reason): "Cannot create \(path): \(reason)"
        case let .openFailed(path, code): "Cannot open \(path): \(String(cString: strerror(code)))"
        case let .writeFailed(path, reason): "Cannot write \(path): \(reason)"
        }
    }
}
