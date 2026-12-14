import DeckCore
import DeckState
import SwiftUI

public struct TodayCard: View {
    @Environment(\.click) private var click
    private let store: TodayStore
    public init(store: TodayStore) {
        self.store = store
    }

    public var body: some View {
        Card("Open work", isPrimary: true) {
            if let list = store.currentList {
                Text("\(list.openCount) open")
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
                CardMessage(text: reason, fix: fix) { click("board.refresh") { store.reload() } }
            }
        }
    }}
