import SwiftUI

struct DeckBox: ViewModifier {
    @Environment(\.palette) private var palette

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
        content
            .background(palette.card, in: shape)
            .overlay { shape.strokeBorder(palette.cardBorder, lineWidth: Spacing.hairline) }
            .shadow(color: palette.shadow, radius: Metrics.shadowRadius, y: Metrics.shadowY)
    }
}
