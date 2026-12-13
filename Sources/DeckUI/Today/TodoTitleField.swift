import DeckState
import SwiftUI

struct TodoTitleField: View {
    @Environment(\.colorScheme) private var scheme
    @Bindable var store: TodayStore
    let placeholder: String
    var font: Font = TypeScale.todoTitle
    @FocusState private var isFocused: Bool

    var body: some View {
        TextField(placeholder, text: $store.editText)
            .textFieldStyle(.plain)
            .font(font)
            .foregroundStyle(Palette.current(scheme).text)
            .focused($isFocused)
            .onAppear { isFocused = true }
            .onChange(of: store.isEditorFrontmost) { _, isFrontmost in
                if isFrontmost { isFocused = true }
            }
    }
}
