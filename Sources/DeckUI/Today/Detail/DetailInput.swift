import SwiftUI

struct DetailInput: ViewModifier {
    @Environment(\.palette) private var palette

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
        content
            .padding(.vertical, Spacing.xs)
            .padding(.horizontal, Spacing.m)
            .background(palette.inputBackground, in: shape)
            .overlay { shape.strokeBorder(palette.selectionBorder, lineWidth: Spacing.hairline) }
    }
}
