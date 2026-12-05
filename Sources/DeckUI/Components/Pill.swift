import SwiftUI

struct Pill: View {
    var text: String
    var foreground: Color
    var background: Color

    var body: some View {
        Text(text)
            .font(TypeScale.meta)
            .lineLimit(1)
            .fixedSize()
            .foregroundStyle(foreground)
            .padding(.horizontal, Spacing.tagHorizontal)
            .padding(.vertical, Spacing.xxs)
            .background(background, in: Capsule())
    }
}
