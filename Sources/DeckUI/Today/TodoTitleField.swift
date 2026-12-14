import DeckState
import SwiftUI

struct TodoTitleField: View {
    @Environment(\.palette) private var palette
    @Bindable var store: TodayStore
    let placeholder: String
    var font: Font = TypeScale.todoTitle
    @FocusState private var isFocused: Bool

    var body: some View {
        TextField(placeholder, text: $store.editText)
            .textFieldStyle(.plain)
            .font(font)
            .foregroundStyle(palette.text)
            .focused($isFocused)
            .onAppear { isFocused = true }
            .onChange(of: store.isEditorFrontmost) { _, isFrontmost in
                if isFrontmost { isFocused = true }
            }
    }
}
