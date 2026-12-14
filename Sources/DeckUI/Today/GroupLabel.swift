import SwiftUI

struct GroupLabel: View {
    @Environment(\.colorScheme) private var scheme
    var title: String
    var detail: String?
    var isAccent = false
    var isWarning = false
    var key: (cap: String, label: String)?

    var body: some View {
        let palette = Palette.current(scheme)
        HStack(alignment: .firstTextBaseline, spacing: Spacing.m) {
            Text(title.uppercased())
                .font(TypeScale.label)
                .tracking(TypeScale.labelTracking)
                .foregroundStyle(isAccent ? palette.accent : palette.text3)
            if let detail {
                Text(detail)
                    .font(TypeScale.caption)
                    .foregroundStyle(isWarning ? palette.warn : palette.text3)
            }
            Spacer(minLength: .zero)
            if let key {
                HStack(spacing: Spacing.xs) {
                    Keycap(key.cap)
                    Text(key.label)
                        .font(TypeScale.caption)
                        .foregroundStyle(palette.text3)
                }
            }
        }
        .lineLimit(1)
        .padding(.horizontal, Spacing.xl)
        .padding(.top, Spacing.xl)
        .padding(.bottom, Spacing.xs)
    }
}
