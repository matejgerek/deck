import Foundation

public enum DictationError: Error, Hashable, Sendable {
    case notAuthorized
    case assetsMissing
    case localeUnsupported
    case unavailable
    case audioFailed
    case timedOut
}
