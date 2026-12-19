import SwiftUI

struct OptionMenuView<Option: Hashable>: View {
    var header: String
    var options: [Option]
    var selected: Int
    var titleFont: Font = TypeScale.menuOption
    var title: (Option) -> String
    var hint: (Option) -> String
    var pick: (Int) -> Void
    var cancel: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: .zero) {
            MenuHeader(text: header)
            ForEach(Array(options.enumerated()), id: \.element) { index, option in
                MenuOptionRow(
                    number: index + 1,
                    title: title(option),
                    hint: hint(option),
                    titleFont: titleFont,
                    isSelected: index == selected
                ) { pick(index) }
            }
        }
        .modifier(FloatingCard(width: Metrics.menuWidth, top: Metrics.menuTop, padding: Spacing.menuPadding, dismiss: cancel))
    }
}
