import Foundation

public struct TodoWriteReport: Hashable, Sendable, Codable {
    public var path: TodoWritePath
    public var attempts: Int
    public var confirmTime: Duration

    public init(path: TodoWritePath, attempts: Int, confirmTime: Duration) {
        self.path = path
        self.attempts = attempts
        self.confirmTime = confirmTime
    }
}
