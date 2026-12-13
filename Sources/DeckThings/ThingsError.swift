import Foundation

public enum ThingsError: Error, Hashable, Sendable {
    case databaseNotFound
    case databaseUnreadable
    case authTokenMissing
    case todoNotFound(String)
    case projectNotFound(String)
    case headingNotInProject(String)
    case projectHasOpenTodos(Int)
    case urlNotOpened
    case appleScriptFailed(code: Int)
    case appleScriptTimedOut
    case unsupported(String)
    case writeNotConfirmed(String)
}
