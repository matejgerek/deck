import DeckCore
import DeckState
import SwiftUI

struct DetailNotes: View {
    @Environment(\.colorScheme) private var scheme
    @Bindable var store: TodayStore
    let todo: Todo
    let isEditing: Bool
    @FocusState private var isFocused: Bool

    var body: some View {
        let palette = Palette.current(scheme)
        if isEditing {
            editor(palette)
        } else {
            let shown = store.unsavedNotes[todo.id].map { MeetingReference.split($0).notes }
                ?? MeetingReference.split(todo.notes).notes
            if shown.isEmpty {
                Text("Notes").font(TypeScale.notes).foregroundStyle(palette.text3)
            } else {
                let clamp = NotesText.clamped(shown, lines: Metrics.notesClampLines)
                VStack(alignment: .leading, spacing: Spacing.xs) {
                    Text(NotesText.attributed(clamp.text, link: palette.accent))
                        .font(TypeScale.notes)
                        .foregroundStyle(palette.text)
                        .lineLimit(Metrics.notesClampLines)
                        .fixedSize(horizontal: false, vertical: true)
                        .textSelection(.enabled)
                    if clamp.hidden > 0 {
                        Text("+ \(clamp.hidden) more lines · ↵ to read all and edit")
                            .font(TypeScale.caption)
                            .foregroundStyle(palette.accent)
                    }
                }
            }
        }
    }

    private func editor(_ palette: Palette) -> some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            TextEditor(text: $store.editText)
                .font(TypeScale.notes)
                .foregroundStyle(palette.text)
                .scrollContentBackground(.hidden)
                .scrollIndicators(.never)
                .focused($isFocused)
                .padding(Spacing.editorText)
                .frame(minHeight: Metrics.notesEditorMin, maxHeight: Metrics.notesEditorMax)
                .fixedSize(horizontal: false, vertical: true)
                .background(palette.inputBackground, in: RoundedRectangle(cornerRadius: Radius.button, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
                        .strokeBorder(palette.selectionBorder, lineWidth: Spacing.hairline)
                }
                .onAppear { isFocused = true }
            HStack {
                Text("Links stay clickable when you leave the editor")
                Spacer()
                Text("\(store.editText.count.formatted()) / \(TodayStore.notesLimit.formatted())")
                    .foregroundStyle(store.editText.count > TodayStore.notesLimit ? palette.warn : palette.text3)
            }
            .font(TypeScale.meta)
            .foregroundStyle(palette.text3)
        }
    }
}
