import SwiftUI

public struct Row<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.columnFocus) private var columnFocus
    private let isSelected: Bool
    private let isHighlighted: Bool
    private let tint: Color?
    private let spacing: CGFloat
    private let content: Content

    public init(
        isSelected: Bool = false,
        isHighlighted: Bool = false,
        tint: Color? = nil,
        spacing: CGFloat = Spacing.xl,
        @ViewBuilder content: () -> Content
    ) {
        self.isSelected = isSelected
        self.isHighlighted = isHighlighted
        self.tint = tint
        self.spacing = spacing
        self.content = content()
    }

    public var body: some View {
        let palette = Palette.current(scheme)
        let style = SelectionStyle(palette: palette, focus: columnFocus)
        let shape = RoundedRectangle(cornerRadius: Radius.row, style: .continuous)
        HStack(alignment: .top, spacing: spacing) {
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, Spacing.rowVertical)
        .padding(.horizontal, Spacing.rowHorizontal)
        .foregroundStyle(isSelected ? style.text : palette.text)
        .background(background(palette, style), in: shape)
        .overlay { shape.strokeBorder(isSelected ? style.border : .clear, lineWidth: Spacing.hairline) }
        .contentShape(shape)
    }

    private func background(_ palette: Palette, _ style: SelectionStyle) -> Color {
        if isSelected { return style.background }
        if let tint { return tint }
        return isHighlighted ? palette.nowBackground : .clear
    }
}
