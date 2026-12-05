import Foundation

public struct TimeoutError: Error, Hashable, Sendable {
    public let limit: Duration
}
