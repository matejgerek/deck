import SwiftUI

struct MeetingButton: View {
    @Environment(\.colorScheme) private var scheme
    var title: String
    var key: String?
    var style: MeetingButtonStyle = .plain
    var height: CGFloat = Metrics.button
    var font: Font = TypeScale.button
    var action: () -> Void

    var body: some View {
        let palette = Palette.current(scheme)
        let shape = RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
        Button(action: action) {
            HStack(spacing: Spacing.m) {
                Text(title)
                if let key {
                    Keycap(key).accessibilityHidden(true)
                }
            }
            .font(font)
            .foregroundStyle(foreground(palette))
            .padding(.horizontal, height < Metrics.button ? Spacing.m : Spacing.xl)
            .frame(height: height)
            .background(background(palette), in: shape)
            .overlay { shape.strokeBorder(border(palette), lineWidth: Spacing.hairline) }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .fixedSize()
    }

    private func foreground(_ palette: Palette) -> Color {
        switch style {
        case .plain: palette.text
        case .primary: palette.primaryText
        case .record: MeetingsPalette.current(scheme).onRecord
        }
    }

    private func background(_ palette: Palette) -> Color {
        switch style {
        case .plain: palette.buttonBackground
        case .primary: palette.primaryBackground
        case .record: palette.record
        }
    }

    private func border(_ palette: Palette) -> Color {
        switch style {
        case .plain: palette.buttonBorder
        case .primary: palette.primaryBackground
        case .record: palette.record
        }
    }
}
