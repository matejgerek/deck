import SwiftUI

struct DoneRow: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.columnFocus) private var columnFocus
    let label: String
    let isExpanded: Bool
    let isSelected: Bool
    let showsAction: Bool
    let toggle: () -> Void

    var body: some View {
        let palette = Palette.current(scheme)
        let style = SelectionStyle(palette: palette, focus: columnFocus)
        let shape = RoundedRectangle(cornerRadius: Radius.row, style: .continuous)
        HStack(spacing: Spacing.m) {
            Image(systemName: "chevron.right")
                .font(TypeScale.chevron)
                .foregroundStyle(palette.text3)
                .rotationEffect(.degrees(isExpanded ? Metrics.chevronOpen : .zero))
                .frame(width: Metrics.chevron)
            Text(label.uppercased())
                .font(TypeScale.label)
                .tracking(TypeScale.labelTracking)
                .foregroundStyle(palette.text3)
            Spacer(minLength: .zero)
            if showsAction {
                Text(isExpanded ? "Collapse ↵" : "Expand ↵")
                    .font(TypeScale.caption)
                    .foregroundStyle(palette.text3)
            }
        }
        .padding(.vertical, Spacing.m)
        .padding(.horizontal, Spacing.rowHorizontal)
        .background(isSelected ? style.background : .clear, in: shape)
        .overlay { shape.strokeBorder(isSelected ? style.border : .clear, lineWidth: Spacing.hairline) }
        .contentShape(shape)
        .onTapGesture(perform: toggle)
        .padding(.top, Spacing.s)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue(isExpanded ? "Expanded" : "Collapsed")
        .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : .isButton)
        .accessibilityAction(.default, toggle)
    }
}
