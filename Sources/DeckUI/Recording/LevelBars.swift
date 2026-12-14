import SwiftUI

struct LevelBars: View {
    @Environment(\.palette) private var palette
    var levels: [Double]

    var body: some View {
        HStack(spacing: Spacing.xxs) {
            ForEach(Array(levels.enumerated()), id: \.offset) { _, level in
                RoundedRectangle(cornerRadius: Radius.bar)
                    .fill(palette.record)
                    .frame(width: Metrics.levelBarWidth, height: Metrics.levelBarFloor + Metrics.levelBarRange * min(1, max(0, level)))
            }
        }
        .frame(height: Metrics.levelBarsHeight)
        .animation(.linear(duration: Motion.levelUpdate), value: levels)
        .accessibilityHidden(true)
    }
}
