import Foundation

struct OptimisticWrite<Change: OptimisticChange>: Hashable, Sendable {
    let id: UUID
    let change: Change
    var sentAt: Date?
}
