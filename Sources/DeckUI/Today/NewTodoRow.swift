import DeckState
import SwiftUI

struct NewTodoRow: View {
    @Environment(\.colorScheme) private var scheme
    let store: TodayStore

    var body: some View {
        let palette = Palette.current(scheme)
        Row(isSelected: true) {
            CheckBox(isOn: false) {}
                .disabled(true)
            TodoTitleField(store: store, placeholder: "New to-do for Today, e.g. Call the bank #admin")
            Text("Things · Today")
                .font(TypeScale.caption)
                .foregroundStyle(palette.text2)
                .fixedSize()
        }
    }
}
