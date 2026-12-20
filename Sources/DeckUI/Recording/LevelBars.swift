import SwiftUI

struct LevelBars: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var levels: [Double]

    var body: some View {
        let palette = Palette.current(scheme)
        HStack(spacing: Spacing.xxs) {
            ForEach(Array(levels.enumerated()), id: \.offset) { _, level in
                RoundedRectangle(cornerRadius: Radius.bar)
                    .fill(palette.record)
                    .frame(width: Metrics.levelBarWidth, height: Metrics.levelBarFloor + Metrics.levelBarRange * min(1, max(0, level)))
            }
        }
        .frame(height: Metrics.levelBarsHeight)
        .animation(reduceMotion ? nil : .linear(duration: Motion.levelUpdate), value: levels)
        .accessibilityHidden(true)
    }
}
