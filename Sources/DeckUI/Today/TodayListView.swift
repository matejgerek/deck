import DeckCore
import DeckState
import SwiftUI

struct TodayListView: View {
    let store: TodayStore
    let list: TodayList
    let blockedAt: (TodayItem) -> Date?
    let linkedTitle: String?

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
                        DoneRow(
                            count: list.done.count,
                            isExpanded: store.showsDone,
                            isSelected: store.isDoneRowSelected,
                            showsAction: store.isFocused && store.isDoneRowSelected
                        ) {
                            store.selectDoneRow()
                            store.toggleDone()
                        }
                        .id(TodayListView.doneRowID)
                        if store.showsDone {
                            rows(list.done)
                        }
                    }
                }
                .animation(Motion.easeOut(Motion.rowChange), value: list)
            }
            .onChange(of: store.selection) { _, id in
                guard let id else { return }
                proxy.scrollTo(id)
            }
            .onChange(of: store.isDoneRowSelected) { _, isSelected in
                guard isSelected else { return }
                proxy.scrollTo(TodayListView.doneRowID)
            }
            .onChange(of: store.detail) { _, detail in
                guard let detail else { return }
                proxy.scrollTo(DetailAnchor(todo: detail.todo, field: detail.field))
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
                        isSelected: store.selection == item.id,
                        isLinked: linkedTitle == item.todo.title
                    )
                }
            }
            .id(item.id)
        }
    }

    private static let newRowID = "new-todo"
    private static let doneRowID = "done-row"
}
