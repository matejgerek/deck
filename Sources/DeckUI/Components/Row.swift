import SwiftUI

public struct Row<Content: View>: View {
    @Environment(\.colorScheme) private var scheme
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
        let shape = RoundedRectangle(cornerRadius: Radius.row, style: .continuous)
        HStack(alignment: .top, spacing: spacing) {
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, Spacing.rowVertical)
        .padding(.horizontal, Spacing.rowHorizontal)
        .foregroundStyle(isSelected ? palette.selectionText : palette.text)
        .background(background(palette), in: shape)
        .overlay { shape.strokeBorder(isSelected ? palette.selectionBorder : .clear, lineWidth: Spacing.hairline) }
        .contentShape(shape)
        .animation(.easeOut(duration: Motion.selection), value: isSelected)
    }

    private func background(_ palette: Palette) -> Color {
        if isSelected { return palette.selectionBackground }
        if let tint { return tint }
        return isHighlighted ? palette.nowBackground : .clear
    }
}
