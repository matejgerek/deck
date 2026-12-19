import SwiftUI

struct NowLine: View {
    @Environment(\.colorScheme) private var scheme
    let now: Date

    var body: some View {
        let palette = Palette.current(scheme)
        HStack(spacing: Spacing.s) {
            Circle()
                .fill(palette.record)
                .frame(width: Metrics.nowDot, height: Metrics.nowDot)
            Rectangle()
                .fill(palette.record)
                .frame(height: Metrics.nowLine)
            Text(DeckFormat.time(now))
                .font(TypeScale.meta.monospacedDigit())
                .foregroundStyle(palette.recordText)
        }
        .padding(.horizontal, Spacing.rowHorizontal)
        .padding(.vertical, Spacing.xxs)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Now, \(DeckFormat.time(now))")
    }
}
