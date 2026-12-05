import SwiftUI

struct KeyButton: View {
    @Environment(\.colorScheme) private var scheme
    var title: String
    var key: String?
    var action: () -> Void

    var body: some View {
        let palette = Palette.current(scheme)
        let shape = RoundedRectangle(cornerRadius: Radius.button, style: .continuous)
        Button(action: action) {
            HStack(spacing: Spacing.m) {
                Text(title)
                if let key { Keycap(key) }
            }
            .font(TypeScale.button)
            .foregroundStyle(palette.text)
            .padding(.horizontal, Spacing.xl)
            .frame(height: Metrics.smallButton)
            .background(palette.buttonBackground, in: shape)
            .overlay { shape.strokeBorder(palette.buttonBorder, lineWidth: Spacing.hairline) }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
    }
}
