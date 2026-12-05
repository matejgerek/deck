import DeckCore
import DeckState
import SwiftUI

public struct TodayCard: View {
    private let store: TodayStore

    public init(store: TodayStore) {
        self.store = store
    }

    public var body: some View {
        Card("Today") {
            if let list = store.currentList {
                Text("\(list.openCount) open · from Things")
            }
        } content: {
            switch store.list {
            case let .content(list):
                TodayListView(store: store, list: list)
            case let .degraded(list, reason):
                CardMessage(text: reason)
                TodayListView(store: store, list: list)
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
