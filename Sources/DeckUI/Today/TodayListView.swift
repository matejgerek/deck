import DeckCore
import DeckState
import SwiftUI

struct TodayListView: View {
    @Environment(\.click) private var click
    let store: TodayStore
    let list: TodayList
    let blockStarts: [String: Date]
    let linkedTitle: String?

    var body: some View {
        let selection = store.selection
        let detail = store.detail
        let editing = store.editing
        let unsaved = store.unsavedNotes
        let section = { (items: [TodayItem]) in
            rows(items, selection: selection, detail: detail, editing: editing, unsaved: unsaved)
        }
        let isDoneRowSelected = store.isDoneRowSelected
        ScrollViewReader { proxy in
            FitScrollView {
                LazyVStack(alignment: .leading, spacing: .zero) {
                    if editing == .newTodo {
                        NewTodoRow(store: store).id(TodayListView.newRowID)
                    }
                    section(list.today)
                    if !list.evening.isEmpty {
                        SectionLabel(title: "This Evening")
                        section(list.evening)
                    }
                    if !list.done.isEmpty {
                        DoneRow(
                            count: list.done.count,
                            isExpanded: store.showsDone,
                            isSelected: isDoneRowSelected,
                            showsAction: store.isFocused && isDoneRowSelected
                        ) {
                            click("today.done.toggle") {
                                store.selectDoneRow()
                                store.toggleDone()
                            }
                        }
                        .id(TodayListView.doneRowID)
                        if store.showsDone {
                            section(list.done)
                        }
                    }
                }
                .animation(Motion.easeOut(Motion.rowChange), value: list)
            }
            .onChange(of: selection) { _, id in
                guard let id else { return }
                proxy.scrollTo(id)
            }
            .onChange(of: isDoneRowSelected) { _, isSelected in
                guard isSelected else { return }
                proxy.scrollTo(TodayListView.doneRowID)
            }
            .onChange(of: detail) { _, detail in
                guard let detail else { return }
                proxy.scrollTo(DetailAnchor(todo: detail.todo, field: detail.field))
            }
            .onChange(of: editing) { _, editing in
                guard editing == .newTodo else { return }
                proxy.scrollTo(TodayListView.newRowID)
            }
        }
    }

    private func rows(
        _ items: [TodayItem],
        selection: TodoID?,
        detail: TodoDetail?,
        editing: TodoEditing?,
        unsaved: [TodoID: String]
    ) -> some View {
        ForEach(items) { item in
            Group {
                if let detail, detail.todo == item.id {
                    TodoDetailCard(store: store, item: item, today: list.day, field: detail.field)
                } else {
                    TodoRow(
                        store: store,
                        item: item,
                        today: list.day,
                        blockedAt: item.isDone ? nil : blockStarts[item.todo.title],
                        isSelected: selection == item.id,
                        isEditing: editing == .title(item.id),
                        isUnsaved: unsaved[item.id] != nil,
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
