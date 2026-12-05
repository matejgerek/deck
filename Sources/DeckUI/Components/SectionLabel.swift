import SwiftUI

struct SectionLabel: View {
    @Environment(\.colorScheme) private var scheme
    var title: String

    var body: some View {
        Text(title.uppercased())
            .font(TypeScale.label)
            .tracking(TypeScale.labelTracking)
            .foregroundStyle(Palette.current(scheme).text3)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, Spacing.xl)
            .padding(.top, Spacing.xl)
            .padding(.bottom, Spacing.xs)
    }
}
