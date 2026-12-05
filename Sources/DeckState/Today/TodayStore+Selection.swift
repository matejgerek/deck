import DeckCore
import Foundation

extension TodayStore {
    public var selection: TodoID? {
        guard let order = currentList?.order, !order.isEmpty else { return nil }
        if let selectedID, order.contains(selectedID) { return selectedID }
        return order.first
    }

    public func select(_ id: TodoID) {
        selectedID = id
        focus.area = .today
    }

    public func move(by offset: Int) {
        guard let order = currentList?.order, !order.isEmpty else { return }
        let index = selection.flatMap { order.firstIndex(of: $0) } ?? 0
        selectedID = order[max(0, min(order.count - 1, index + offset))]
    }

    func keepPosition(of id: TodoID, while change: () -> Void) {
        let before = currentList?.order ?? []
        guard selection == id, let index = before.firstIndex(of: id) else {
            change()
            return
        }
        change()
        let after = currentList?.order ?? []
        guard !after.isEmpty else { return }
        selectedID = after[min(index, after.count - 1)]
    }

    var selectedItem: TodayItem? {
        selection.flatMap { currentList?.item($0) }
    }
}
