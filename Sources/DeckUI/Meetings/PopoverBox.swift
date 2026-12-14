import SwiftUI

struct PopoverBox: ViewModifier {
    @Environment(\.palette) private var palette

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
        content
            .background(palette.popover, in: shape)
            .clipShape(shape)
            .overlay { shape.strokeBorder(palette.cardBorder, lineWidth: Spacing.hairline) }
            .shadow(color: MeetingsPalette.dark.popoverShadow, radius: Metrics.popoverShadowRadius, y: Metrics.popoverShadowY)
    }
}
