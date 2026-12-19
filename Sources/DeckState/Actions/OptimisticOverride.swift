import Foundation

struct OptimisticOverride<Change: OptimisticChange>: Hashable, Sendable {
    private let original: Change.Item
    private var writes: [OptimisticWrite<Change>] = []

    init(original: Change.Item) {
        self.original = original
    }

    var item: Change.Item {
        writes.reduce(original) { $1.change.applied(to: $0) }
    }

    var isSent: Bool { writes.allSatisfy { $0.sentAt != nil } }

    mutating func add(_ change: Change) -> UUID {
        let write = OptimisticWrite(id: UUID(), change: change)
        writes.append(write)
        return write.id
    }

    mutating func markSent(_ write: UUID, at moment: Date) {
        guard let index = writes.firstIndex(where: { $0.id == write }) else { return }
        writes[index].sentAt = moment
    }

    func without(_ write: UUID) -> Self? {
        var rest = self
        rest.writes.removeAll { $0.id == write }
        return rest.writes.isEmpty ? nil : rest
    }

    func isNeeded(over base: Change.Item?, at moment: Date, window: TimeInterval) -> Bool {
        guard isSent, let last = writes.compactMap(\.sentAt).max() else { return true }
        if let base, Change.isSatisfied(item, by: base) { return false }
        return moment.timeIntervalSince(last) < window
    }
}
