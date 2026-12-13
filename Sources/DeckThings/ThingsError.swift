import Foundation

public enum ThingsError: Error, Hashable, Sendable {
    case databaseNotFound
    case databaseUnreadable
    case authTokenMissing
    case todoNotFound(String)
    case urlNotOpened
    case appleScriptFailed(code: Int)
    case appleScriptTimedOut
    case unsupported(String)
    case writeNotConfirmed(String)
    case notImplemented(String)
}
