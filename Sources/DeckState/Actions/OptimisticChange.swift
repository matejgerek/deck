import DeckCore

protocol OptimisticChange: Hashable, Sendable {
    associatedtype Item: Hashable, Sendable

    func applied(to item: Item) -> Item
    static func isSatisfied(_ expected: Item, by base: Item) -> Bool
}
