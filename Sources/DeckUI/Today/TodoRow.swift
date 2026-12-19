import DeckCore
import DeckState
import SwiftUI

struct TodoRow: View {
    @Environment(\.click) private var click
    @Environment(\.colorScheme) private var scheme
    @Environment(\.columnFocus) private var columnFocus
    let store: TodayStore
    let item: TodayItem
    let today: Day
    let isSelected: Bool
    let isEditing: Bool
    let isUnsaved: Bool
    var showsPlace = true

    var body: some View {
        let palette = Palette.current(scheme)
        let style = SelectionStyle(palette: palette, focus: columnFocus)
        Row(isSelected: isSelected, tint: tint(palette)) {
            CheckBox(isOn: item.isDone) { click("today.complete.x") { store.toggleComplete(item.id) } }
            VStack(alignment: .leading, spacing: Spacing.xs) {
                if isEditing {
                    TodoTitleField(store: store, placeholder: "To-do title")
                } else {
                    Text(item.todo.title)
                        .font(item.isDone && !item.isLingering ? TypeScale.doneTitle : TypeScale.todoTitle)
                        .strikethrough(item.isDone)
                        .foregroundStyle(item.isDone ? palette.text3 : isSelected ? style.text : palette.text)
                }
                if !item.isDone || item.isLingering {
                    TodoMeta(item: item, today: today, isUnsaved: isUnsaved, showsPlace: showsPlace)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .onTapGesture { click("today.select") { store.select(item.id) } }
            .simultaneousGesture(
                TapGesture(count: 2).onEnded { click("today.detail") { store.openDetail(item.id) } },
                including: isEditing ? .subviews : .all
            )
            .accessibilityElement(children: isEditing ? .contain : .combine)
            .accessibilityAddTraits(isEditing ? [] : .isButton)
            .accessibilityAddTraits(isSelected ? .isSelected : [])
            .accessibilityAction { click("today.select") { store.select(item.id) } }
            .accessibilityAction(named: "Open details") { click("today.detail") { store.openDetail(item.id) } }
        }
        .agentRing(.todo(item.id))
    }

    private func tint(_ palette: Palette) -> Color? {
        if item.isLingering { return palette.check.opacity(Metrics.justDoneTint) }
        if item.isFresh { return palette.accent.opacity(Metrics.freshTint) }
        return nil
    }
}
