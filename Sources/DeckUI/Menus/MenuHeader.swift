import SwiftUI

struct MenuHeader: View {
    @Environment(\.palette) private var palette
    var text: String

    var body: some View {
        Text(text)
            .font(TypeScale.note)
            .foregroundStyle(palette.text2)
            .lineLimit(1)
            .padding(.horizontal, Spacing.xs)
            .padding(.bottom, Spacing.m)
    }
}
