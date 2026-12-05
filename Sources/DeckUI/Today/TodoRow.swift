import DeckCore
import SwiftUI

struct TodoRow: View {
    @Environment(\.colorScheme) private var scheme
    var todo: Todo
    var today: Day

    var body: some View {
        let palette = Palette.current(scheme)
        let isDone = todo.status != .open
        Row {
            Circle()
                .strokeBorder(isDone ? palette.check : palette.checkbox, lineWidth: Metrics.checkboxStroke)
                .background(Circle().fill(isDone ? palette.check : .clear))
                .frame(width: Metrics.checkbox, height: Metrics.checkbox)
                .padding(.top, Spacing.hairline)
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text(todo.title)
                    .font(isDone ? TypeScale.doneTitle : TypeScale.todoTitle)
                    .strikethrough(isDone)
                    .foregroundStyle(isDone ? palette.text3 : palette.text)
                if !isDone {
                    meta(palette)
                }
            }
        }
    }

    private func meta(_ palette: Palette) -> some View {
        HStack(spacing: Spacing.s) {
            if let place = todo.project ?? todo.area {
                Text(place)
            }
            ForEach(todo.tags, id: \.self) { Tag($0) }
            if let deadline = todo.deadline {
                Text("⚑ \(DeckFormat.deadline(deadline, today: today))")
                    .foregroundStyle(deadline <= today ? palette.hot : palette.text2)
            }
            if let reminder = todo.reminder, todo.isEvening {
                Text("◷ Reminder \(DeckFormat.time(reminder))").foregroundStyle(palette.accent)
            }
            if let checklist = todo.checklist {
                Text("☰ \(checklist.done)/\(checklist.total)")
            }
        }
        .font(TypeScale.meta)
        .foregroundStyle(palette.text2)
    }
}
