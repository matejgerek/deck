import DeckState
import SwiftUI

struct NewTodoRow: View {
    @Environment(\.palette) private var palette
    let store: TodayStore

    var body: some View {
        Row(isSelected: true) {
            CheckBox(isOn: false) {}
                .disabled(true)
            ZStack(alignment: .leading) {
                TodoTitleField(store: store, placeholder: "New to-do, e.g. Call the bank #admin @project")
                if let place = store.newTodoPlace {
                    HStack(spacing: Spacing.s) {
                        Text(store.editText).font(TypeScale.todoTitle).lineLimit(1).fixedSize().hidden()
                        PlaceChip(place)
                    }
                    .allowsHitTesting(false)
                }
            }
            Text("Anytime")
                .font(TypeScale.caption)
                .foregroundStyle(palette.text2)
                .fixedSize()
        }
    }
}
