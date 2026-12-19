import DeckCore
import DeckState
import SwiftUI

public struct EventEditor: View {
    @Environment(\.click) private var click
    @Environment(\.colorScheme) private var scheme
    @Bindable private var store: ScheduleStore
    @FocusState private var isTitleFocused: Bool

    public init(store: ScheduleStore) {
        self.store = store
    }

    public var body: some View {
        if let editing = store.editing {
            editor(editing, palette: Palette.current(scheme))
        }
    }

    private func editor(_ editing: EventEditing, palette: Palette) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xxl) {
            Text("Edit event").font(TypeScale.note).foregroundStyle(palette.text3)
            TextField("Event title", text: $store.editTitle)
                .textFieldStyle(.plain)
                .font(TypeScale.editorTitle)
                .foregroundStyle(palette.text)
                .focused($isTitleFocused)
                .onAppear { isTitleFocused = true }
            HStack(spacing: Spacing.m) {
                let range = Text("\(DeckFormat.time(editing.start)) – \(DeckFormat.time(editing.end))")
                let length = Text("· \(DeckFormat.length(minutes: editing.minutes))").foregroundStyle(palette.text3)
                Text("\(range) \(length)")
                    .font(TypeScale.editorRange)
                    .foregroundStyle(palette.text)
                    .frame(maxWidth: .infinity, alignment: .leading)
                MeetingButton(title: "−15") { click("schedule.editor.earlier") { store.shiftEdit(by: -ScheduleStore.editStep) } }
                MeetingButton(title: "+15") { click("schedule.editor.later") { store.shiftEdit(by: ScheduleStore.editStep) } }
                MeetingButton(title: "Longer") { click("schedule.editor.longer") { store.resizeEdit(by: ScheduleStore.editStep) } }
            }
            HStack(spacing: Spacing.m) {
                Circle()
                    .fill(editing.color.map { Color($0) } ?? palette.text3)
                    .frame(width: Metrics.calendarSwatch, height: Metrics.calendarSwatch)
                Text(editing.calendarName.map { "\($0) calendar" } ?? "Calendar")
                    .font(TypeScale.editorCalendar)
                    .foregroundStyle(palette.text)
            }
            HStack(spacing: Spacing.m) {
                MeetingButton(title: "Save", style: .primary) { click("schedule.editor.save") { store.saveEdit() } }
                MeetingButton(title: "Cancel") { click("schedule.editor.cancel") { store.cancelEdit() } }
            }
        }
        .modifier(FloatingCard(width: Metrics.editorWidth, top: Metrics.editorTop, padding: Spacing.editorPadding) {
            click("schedule.editor.cancel") { store.cancelEdit() }
        })
    }
}
