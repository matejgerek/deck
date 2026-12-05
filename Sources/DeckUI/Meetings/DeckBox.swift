import SwiftUI

struct DeckBox: ViewModifier {
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        let palette = Palette.current(scheme)
        let shape = RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
        content
            .background(palette.card, in: shape)
            .overlay { shape.strokeBorder(palette.cardBorder, lineWidth: Spacing.hairline) }
            .shadow(color: palette.shadow, radius: Metrics.shadowRadius, y: Metrics.shadowY)
    }
}
