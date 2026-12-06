import DeckCore
import DeckState
import SwiftUI

struct TodayListView: View {
    let store: TodayStore
    let list: TodayList
    let blockedAt: (TodayItem) -> Date?

    var body: some View {
        ScrollViewReader { proxy in
            FitScrollView {
                LazyVStack(alignment: .leading, spacing: .zero) {
                    if store.editing == .newTodo {
                        NewTodoRow(store: store).id(TodayListView.newRowID)
                    }
                    rows(list.today)
                    if !list.evening.isEmpty {
                        SectionLabel(title: "This Evening")
                        rows(list.evening)
                    }
                    if !list.done.isEmpty {
                        SectionLabel(title: "Done")
                        rows(list.done)
                    }
                }
                .animation(.easeOut(duration: Motion.rowChange), value: list)
                .animation(.easeOut(duration: Motion.rowChange), value: store.detail?.todo)
            }
            .onChange(of: store.selection) { _, id in
                guard let id else { return }
                withAnimation(.easeOut(duration: Motion.selection)) { proxy.scrollTo(id) }
            }
            .onChange(of: store.detail) { _, detail in
                guard let detail else { return }
                withAnimation(.easeOut(duration: Motion.selection)) {
                    proxy.scrollTo(DetailAnchor(todo: detail.todo, field: detail.field))
                }
            }
            .onChange(of: store.editing) { _, editing in
                guard editing == .newTodo else { return }
                proxy.scrollTo(TodayListView.newRowID)
            }
        }
    }

    private func rows(_ items: [TodayItem]) -> some View {
        ForEach(items) { item in
            Group {
                if let detail = store.detail, detail.todo == item.id {
                    TodoDetailCard(store: store, item: item, today: list.day, field: detail.field)
                } else {
                    TodoRow(
                        store: store,
                        item: item,
                        today: list.day,
                        blockedAt: item.isDone ? nil : blockedAt(item),
                        isSelected: store.isFocused && store.selection == item.id
                    )
                }
            }
            .id(item.id)
        }
    }

    private static let newRowID = "new-todo"
}
