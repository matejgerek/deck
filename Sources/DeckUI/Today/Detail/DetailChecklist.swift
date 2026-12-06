import DeckCore
import DeckState
import SwiftUI

struct DetailChecklist: View {
    @Environment(\.colorScheme) private var scheme
    let store: TodayStore
    let todo: Todo
    let isRinged: Bool
    let isAdding: Bool

    var body: some View {
        let palette = Palette.current(scheme)
        VStack(alignment: .leading, spacing: Spacing.s) {
            ForEach(Array(todo.checklistItems.enumerated()), id: \.offset) { _, item in
                HStack(spacing: Spacing.l) {
                    box(item.isDone, palette)
                    Text(item.title)
                        .font(TypeScale.notes)
                        .strikethrough(item.isDone)
                        .foregroundStyle(item.isDone ? palette.text3 : palette.text)
                }
            }
            if isAdding {
                HStack(spacing: Spacing.l) {
                    box(false, palette)
                    TodoTitleField(store: store, placeholder: "New checklist item", font: TypeScale.notes)
                        .modifier(DetailInput())
                }
            } else if isRinged {
                Text("↵ add an item · ticking happens in the to-do app")
                    .font(TypeScale.caption)
                    .foregroundStyle(palette.text3)
            }
        }
    }

    private func box(_ isDone: Bool, _ palette: Palette) -> some View {
        let shape = RoundedRectangle(cornerRadius: Radius.checklistBox, style: .continuous)
        return shape
            .strokeBorder(isDone ? palette.check : palette.checkbox, lineWidth: Metrics.checkboxStroke)
            .background(shape.fill(isDone ? palette.check : .clear))
            .frame(width: Metrics.checklistBox, height: Metrics.checklistBox)
    }
}
