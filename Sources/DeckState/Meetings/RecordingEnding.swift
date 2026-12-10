import Foundation

public struct RecordingEnding: Hashable, Sendable {
    public var reason: RecordingEndingReason
    public var deadline: Date
    public var length: Duration

    public init(reason: RecordingEndingReason, deadline: Date, length: Duration) {
        self.reason = reason
        self.deadline = deadline
        self.length = length
    }
}
