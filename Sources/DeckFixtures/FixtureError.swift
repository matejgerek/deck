import Foundation

public enum FixtureError: Error, Hashable, Sendable {
    case unavailable
    case simulatedFailure
    case notFound
    case notImplemented(String)
}
