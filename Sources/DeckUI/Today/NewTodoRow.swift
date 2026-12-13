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
            ZStack(alignment: .leading) {
                TodoTitleField(store: store, placeholder: "New to-do for Today, e.g. Call the bank #admin @project")
                if let place = store.newTodoPlace {
                    HStack(spacing: Spacing.s) {
                        Text(store.editText).font(TypeScale.todoTitle).lineLimit(1).fixedSize().hidden()
                        PlaceChip(place)
                    }
                    .allowsHitTesting(false)
                }
            }
            Text("Today")
                .font(TypeScale.caption)
                .foregroundStyle(palette.text2)
                .fixedSize()
        }
    }
}
