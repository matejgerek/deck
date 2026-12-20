import DeckCore
import DeckState
import SwiftUI

struct TodoDetailCard: View {
    @Environment(\.click) private var click
    @Environment(\.colorScheme) private var scheme
    let store: TodayStore
    let item: TodayItem
    let today: Day
    let field: DetailField

    private var todo: Todo { item.todo }
    private var editing: TodoEditing? { store.editing }

    var body: some View {
        let palette = Palette.current(scheme)
        let shape = RoundedRectangle(cornerRadius: Radius.row, style: .continuous)
        VStack(alignment: .leading, spacing: Spacing.xxs) {
            header(palette)
            box(.notes) {
                DetailNotes(store: store, todo: todo, isEditing: editing == .notes(todo.id))
                    .padding(.leading, Metrics.detailIndent)
            }
            if store.detailFields.contains(.checklist) {
                box(.checklist) {
                    DetailChecklist(
                        store: store,
                        todo: todo,
                        isRinged: isRinged(.checklist),
                        isAdding: editing == .checklistItem(todo.id)
                    )
                    .padding(.leading, Metrics.detailIndent)
                }
            }
            properties(palette)
            statusLines
            footer(palette)
        }
        .padding(Spacing.detailCard)
        .background(palette.popover, in: shape)
        .overlay { shape.strokeBorder(palette.selectionBorder, lineWidth: Spacing.hairline) }
        .shadow(color: palette.shadow, radius: Metrics.shadowRadius, y: Metrics.shadowY)
        .padding(.vertical, Spacing.detailMargin)
    }

    private func header(_ palette: Palette) -> some View {
        box(.title) {
            HStack(alignment: .top, spacing: Spacing.xl) {
                CheckBox(isOn: item.isDone) { click("today.detail.complete") { store.completeFromDetail() } }
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    if editing == .title(todo.id) {
                        TodoTitleField(store: store, placeholder: "To-do title", font: TypeScale.detailTitle)
                            .modifier(DetailInput())
                    } else {
                        Text(todo.title)
                            .font(TypeScale.detailTitle)
                            .strikethrough(item.isDone)
                            .foregroundStyle(item.isDone ? palette.text3 : palette.text)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if let place = DetailFormat.place(todo) {
                        Text(place).font(TypeScale.caption).foregroundStyle(palette.text3)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if let deadline = todo.deadline {
                    Text("⚑ \(DeckFormat.deadline(deadline, today: today))")
                        .accessibilityLabel("Deadline \(DeckFormat.deadline(deadline, today: today))")
                        .font(TypeScale.caption)
                        .foregroundStyle(deadline <= today ? palette.hot : palette.text2)
                }
            }
        }
    }

    private func properties(_ palette: Palette) -> some View {
        VStack(alignment: .leading, spacing: .zero) {
            box(.when) {
                DetailProperty(label: "When") { Text(DetailFormat.when(todo, isDone: item.isDone)) }
            }
            if store.detailFields.contains(.project) {
                box(.project) {
                    DetailProperty(label: "Project") { DetailPlace(choice: store.placeChoice(for: todo), isRinged: isRinged(.project)) }
                }
            }
            box(.deadline) {
                DetailProperty(label: "Deadline") {
                    if let deadline = todo.deadline {
                        Text(DetailFormat.deadline(deadline, today: today))
                            .foregroundStyle(deadline <= today ? palette.hot : palette.text)
                    } else {
                        Text("None").foregroundStyle(palette.text3)
                    }
                }
            }
            box(.tags) {
                DetailProperty(label: "Tags") { tags(palette) }
            }
            if let reference = MeetingReference.split(todo.notes).reference {
                box(.meeting) {
                    DetailProperty(label: "Meeting") {
                        Text(reference.title ?? "Open the meeting").foregroundStyle(palette.accent)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func tags(_ palette: Palette) -> some View {
        if editing == .tags(todo.id) {
            TodoTitleField(store: store, placeholder: "Tags, separated by commas", font: TypeScale.property)
                .modifier(DetailInput())
        } else if todo.tags.isEmpty {
            Text("None").foregroundStyle(palette.text3)
        } else {
            HStack(spacing: Spacing.s) {
                ForEach(todo.tags, id: \.self) { Tag($0) }
            }
        }
    }

    @ViewBuilder
    private var statusLines: some View {
        if store.unsavedNotes[todo.id] != nil {
            DetailStatusLine(
                text: "Couldn't save the notes. Your text is kept here.",
                tone: .warn,
                actions: [(key: "↵", title: "Retry on Notes")]
            )
            .padding(.leading, Metrics.detailIndent)
        }
        if editing == .notes(todo.id), store.notesChangedElsewhere {
            DetailStatusLine(
                text: "The notes changed on another device.",
                tone: .info,
                actions: [(key: "⌘↵", title: "Keep mine"), (key: "⇧⌘↵", title: "Use theirs")]
            )
            .padding(.leading, Metrics.detailIndent)
        }
    }

    private func footer(_ palette: Palette) -> some View {
        HStack(spacing: Spacing.s) {
            Text(store.unsavedNotes[todo.id] != nil ? "Not saved yet" : DetailFormat.stamp(todo, now: store.currentDate))
            Spacer()
            Text("Open in app")
            Keycap("O")
        }
        .font(TypeScale.meta)
        .foregroundStyle(palette.text3)
        .padding(.top, Spacing.s)
        .padding(.leading, Metrics.detailIndent + Spacing.fieldHorizontal)
        .overlay(alignment: .top) { Rectangle().fill(palette.divider).frame(height: Spacing.hairline) }
        .padding(.top, Spacing.xs)
    }

    private func isRinged(_ candidate: DetailField) -> Bool {
        field == candidate && editing == nil && store.deadlineMenu == nil && store.deferMenu == nil
    }

    private func isCombined(_ candidate: DetailField) -> Bool {
        switch candidate {
        case .title, .notes, .checklist: false
        case .when, .project, .deadline, .meeting: true
        case .tags: editing != .tags(todo.id)
        }
    }

    private func box(_ candidate: DetailField, @ViewBuilder content: () -> some View) -> some View {
        DetailFieldBox(
            isRinged: isRinged(candidate),
            isCombined: isCombined(candidate),
            action: { click("today.detail.focus") { store.focusField(candidate) } },
            content: content
        )
            .id(DetailAnchor(todo: todo.id, field: candidate))
    }
}
