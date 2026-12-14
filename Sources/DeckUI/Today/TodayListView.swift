import DeckCore
import DeckState
import SwiftUI

struct TodayListView: View {
    @Environment(\.click) private var click
    @Environment(\.colorScheme) private var scheme
    let store: TodayStore
    let list: TodayList
    let blockStarts: [String: Date]
    let linkedTitle: String?

    var body: some View {
        let selection = store.selection
        let detail = store.detail
        let editing = store.editing
        let isDoneRowSelected = store.isDoneRowSelected
        let isOlderRowSelected = store.isOlderRowSelected
        ScrollViewReader { proxy in
            FitScrollView {
                LazyVStack(alignment: .leading, spacing: .zero) {
                    if editing == .newTodo {
                        NewTodoRow(store: store).id(TodayListView.newRowID)
                    }
                    nowSection.id(TodayListView.nowRowID)
                    ForEach(list.groups) { group in
                        GroupLabel(title: group.title, detail: Self.detail(group))
                        rows(group.items, showsPlace: false)
                    }
                    if !list.older.isEmpty {
                        DoneRow(
                            label: "\(list.older.count) older · not edited for 2+ weeks",
                            isExpanded: store.showsOlder,
                            isSelected: isOlderRowSelected,
                            showsAction: store.isFocused && isOlderRowSelected
                        ) {
                            click("today.older.toggle") {
                                store.selectOlderRow()
                                store.toggleOlder()
                            }
                        }
                        .id(TodayListView.olderRowID)
                        if store.showsOlder {
                            rows(list.older, showsPlace: true)
                        }
                    }
                    if !list.done.isEmpty {
                        DoneRow(
                            label: "Done · \(list.done.count)",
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
                            rows(list.done, showsPlace: true)
                        }
                    }
                }
                .animation(Motion.easeOut(Motion.rowChange), value: list)
            }
            .onChange(of: selection) { _, id in
                guard let id else { return }
                scroll(to: id, with: proxy)
            }
            .onChange(of: isDoneRowSelected) { _, isSelected in
                guard isSelected else { return }
                proxy.scrollTo(TodayListView.doneRowID)
            }
            .onChange(of: isOlderRowSelected) { _, isSelected in
                guard isSelected else { return }
                proxy.scrollTo(TodayListView.olderRowID)
            }
            .onChange(of: detail) { _, detail in
                guard let detail else { return }
                if isInNow(detail.todo) { proxy.scrollTo(TodayListView.nowRowID) }
                proxy.scrollTo(DetailAnchor(todo: detail.todo, field: detail.field))
            }
            .onChange(of: editing) { _, editing in
                guard editing == .newTodo else { return }
                proxy.scrollTo(TodayListView.newRowID)
            }
        }
    }

    private func isInNow(_ id: TodoID) -> Bool {
        list.now.contains { $0.id == id }
    }

    // Now's rows live inside one section view, which the lazy list drops once it's far off screen,
    // so bring the section back before scrolling to the row.
    private func scroll(to id: TodoID, with proxy: ScrollViewProxy) {
        guard isInNow(id) else {
            proxy.scrollTo(id)
            return
        }
        proxy.scrollTo(TodayListView.nowRowID)
        Task { @MainActor in
            await Task.yield()
            proxy.scrollTo(id)
        }
    }

    private var nowSection: some View {
        let palette = Palette.current(scheme)
        let count = list.nowCount
        return VStack(alignment: .leading, spacing: .zero) {
            GroupLabel(
                title: "Now",
                detail: list.now.isEmpty ? "Empty" : "\(count) of \(TodayStore.nowLimit)",
                isAccent: true,
                isWarning: count > TodayStore.nowLimit,
                key: (cap: "T", label: "in or out of Now")
            )
            rows(list.now, showsPlace: true)
        }
        .padding(.bottom, list.now.isEmpty ? .zero : Spacing.xs)
        .background(palette.nowBackground, in: RoundedRectangle(cornerRadius: Radius.row, style: .continuous))
        .padding(.bottom, Spacing.s)
    }

    private func rows(_ items: [TodayItem], showsPlace: Bool) -> some View {
        let selection = store.selection
        let detail = store.detail
        let editing = store.editing
        let unsaved = store.unsavedNotes
        return ForEach(items) { item in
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
                        isLinked: linkedTitle == item.todo.title,
                        showsPlace: showsPlace
                    )
                }
            }
            .id(item.id)
        }
    }

    private static func detail(_ group: ProjectGroup) -> String? {
        var parts: [String] = []
        if !group.items.isEmpty { parts.append("\(group.items.count)") }
        if group.inNow > 0 { parts.append("\(group.inNow) in Now") }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private static let newRowID = "new-todo"
    private static let olderRowID = "older-row"
    private static let doneRowID = "done-row"
    private static let nowRowID = "now-section"
}
