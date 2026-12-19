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
            HStack(spacing: Spacing.s) {
                TodoTitleField(store: store, placeholder: "New to-do, e.g. Call the bank #admin @project")
                if let place = store.newTodoPlace {
                    PlaceChip(place)
                }
            }
            Text("Anytime")
                .font(TypeScale.caption)
                .foregroundStyle(palette.text2)
                .fixedSize()
        }
    }
}
