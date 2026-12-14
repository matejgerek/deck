import DeckCore
import DeckState
import SwiftUI

public struct TodayCard: View {
    @Environment(\.click) private var click
    private let store: TodayStore
    private let blockStarts: () -> [String: Date]
    private let linkedTitle: () -> String?

    public init(
        store: TodayStore,
        blockStarts: @escaping () -> [String: Date] = { [:] },
        linkedTitle: @escaping () -> String? = { nil }
    ) {
        self.store = store
        self.blockStarts = blockStarts
        self.linkedTitle = linkedTitle
    }

    public var body: some View {
        Card("Open work", isPrimary: true) {
            if let list = store.currentList {
                Text("\(list.openCount) open")
            }
        } content: {
            switch store.list {
            case let .content(list):
                TodayListView(store: store, list: list, blockStarts: blockStarts(), linkedTitle: linkedTitle())
            case let .degraded(list, reason):
                CardMessage(text: reason)
                TodayListView(store: store, list: list, blockStarts: blockStarts(), linkedTitle: linkedTitle())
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
