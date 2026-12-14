import SwiftUI

struct NowLine: View {
    @Environment(\.palette) private var palette
    let now: Date

    var body: some View {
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
        .accessibilityLabel("Now")
    }
}
