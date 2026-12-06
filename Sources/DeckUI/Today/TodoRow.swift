import DeckCore
import DeckState
import SwiftUI

struct TodoRow: View {
    @Environment(\.colorScheme) private var scheme
    let store: TodayStore
    let item: TodayItem
    let today: Day
    let blockedAt: Date?
    let isSelected: Bool

    var body: some View {
        let palette = Palette.current(scheme)
        Row(isSelected: isSelected, tint: tint(palette)) {
            CheckBox(isOn: item.isDone) { store.toggleComplete(item.id) }
            VStack(alignment: .leading, spacing: Spacing.xs) {
                if store.editing == .title(item.id) {
                    TodoTitleField(store: store, placeholder: "To-do title")
                } else {
                    Text(item.todo.title)
                        .font(item.isDone && !item.isLingering ? TypeScale.doneTitle : TypeScale.todoTitle)
                        .strikethrough(item.isDone)
                        .foregroundStyle(item.isDone ? palette.text3 : isSelected ? palette.selectionText : palette.text)
                }
                if !item.isDone || item.isLingering {
                    TodoMeta(item: item, today: today, blockedAt: blockedAt, isUnsaved: store.unsavedNotes[item.id] != nil)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .onTapGesture { store.select(item.id) }
            .simultaneousGesture(TapGesture(count: 2).onEnded { store.openDetail(item.id) })
        }
    }

    private func tint(_ palette: Palette) -> Color? {
        if item.isLingering { return palette.check.opacity(Metrics.justDoneTint) }
        if item.isFresh { return palette.accent.opacity(Metrics.freshTint) }
        return nil
    }
}
