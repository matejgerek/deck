import Foundation

public struct ChecklistProgress: Hashable, Sendable, Codable {
    public var done: Int
    public var total: Int

    public init(done: Int, total: Int) {
        self.done = done
        self.total = total
    }
}
