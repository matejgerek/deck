import SwiftUI

struct DoneRow: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.columnFocus) private var columnFocus
    let count: Int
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
            Text("Done · \(count)".uppercased())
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
        .animation(Motion.easeOut(Motion.columnFocus), value: isExpanded)
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
    }
}
