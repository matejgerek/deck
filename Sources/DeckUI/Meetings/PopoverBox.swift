import SwiftUI

struct PopoverBox: ViewModifier {
    @Environment(\.colorScheme) private var scheme

    func body(content: Content) -> some View {
        let palette = Palette.current(scheme)
        let shape = RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
        content
            .background(palette.popover, in: shape)
            .clipShape(shape)
            .overlay { shape.strokeBorder(palette.cardBorder, lineWidth: Spacing.hairline) }
            .shadow(color: MeetingsPalette.current(scheme).popoverShadow, radius: Metrics.popoverShadowRadius, y: Metrics.popoverShadowY)
    }
}
