import SwiftUI

struct DetailInput: ViewModifier {
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        let palette = Palette.current(scheme)
        let shape = RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
        content
            .padding(.vertical, Spacing.xs)
            .padding(.horizontal, Spacing.m)
            .background(palette.inputBackground, in: shape)
            .overlay { shape.strokeBorder(palette.selectionBorder, lineWidth: Spacing.hairline) }
    }
}
