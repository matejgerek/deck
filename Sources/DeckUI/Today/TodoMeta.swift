import DeckCore
import DeckState
import SwiftUI

struct TodoMeta: View {
    @Environment(\.colorScheme) private var scheme
    let item: TodayItem
    let today: Day
    let blockedAt: Date?
    var isUnsaved = false

    var body: some View {
        let palette = Palette.current(scheme)
        let todo = item.todo
        HStack(spacing: Spacing.s) {
            if let place = item.place {
                HStack(spacing: Spacing.placeMetaIcon) {
                    PlaceIcon(todo.project != nil ? .project : .area)
                    Text(place)
                }
            }
            ForEach(item.tags, id: \.self) { Tag($0) }
            if let estimate = item.estimate {
                Text("· \(estimate)")
            }
            if let deadline = todo.deadline {
                Text("⚑ \(BoardFormat.deadline(deadline, today: today))")
                    .foregroundStyle(deadline <= today ? palette.hot : palette.text2)
            }
            if let blockedAt {
                Text("◷ \(DeckFormat.time(blockedAt))").foregroundStyle(palette.accent)
            }
            if let checklist = todo.checklist {
                Text("☰ \(checklist.done)/\(checklist.total)")
            }
            if isUnsaved {
                Text("¶ Not saved").foregroundStyle(palette.warn)
            } else if item.hasNotes {
                Text("¶")
            }
            if let reminder = todo.reminder, todo.isEvening {
                Text("◷ Reminder \(DeckFormat.time(reminder))").foregroundStyle(palette.accent)
            }
        }
        .font(TypeScale.meta)
        .foregroundStyle(palette.text2)
        .lineLimit(1)
    }
}
