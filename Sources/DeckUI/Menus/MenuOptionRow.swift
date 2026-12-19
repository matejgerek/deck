import SwiftUI

struct MenuOptionRow: View {
    var number: Int
    var title: String
    var hint: String
    var titleFont: Font = TypeScale.menuOption
    var isSelected: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            Row(isSelected: isSelected) {
                Keycap("\(number)").accessibilityHidden(true)
                Text(title).font(titleFont).frame(maxWidth: .infinity, alignment: .leading)
                Text(hint).font(TypeScale.note).opacity(Metrics.suggestionMetaOpacity)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
