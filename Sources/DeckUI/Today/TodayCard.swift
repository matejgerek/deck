import DeckCore
import DeckState
import SwiftUI

public struct TodayCard: View {
    private let store: TodayStore
    private let blockedAt: (TodayItem) -> Date?

    public init(store: TodayStore, blockedAt: @escaping (TodayItem) -> Date? = { _ in nil }) {
        self.store = store
        self.blockedAt = blockedAt
    }

    public var body: some View {
        Card("Today") {
            if let list = store.currentList {
                Text("\(list.openCount) open · from Things")
            }
        } content: {
            switch store.list {
            case let .content(list):
                TodayListView(store: store, list: list, blockedAt: blockedAt)
            case let .degraded(list, reason):
                CardMessage(text: reason)
                TodayListView(store: store, list: list, blockedAt: blockedAt)
            case let .empty(reason):
                if store.editing == .newTodo {
                    NewTodoRow(store: store)
                }
                CardMessage(text: reason)
            case let .unavailable(reason, fix):
                CardMessage(text: reason, fix: fix) { store.reload() }
            }
        }
    }
}
