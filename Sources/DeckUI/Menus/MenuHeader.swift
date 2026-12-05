import SwiftUI

struct MenuHeader: View {
    @Environment(\.colorScheme) private var scheme
    var text: String

    var body: some View {
        Text(text)
            .font(TypeScale.note)
            .foregroundStyle(Palette.current(scheme).text2)
            .lineLimit(1)
            .padding(.horizontal, Spacing.xs)
            .padding(.bottom, Spacing.m)
    }
}
