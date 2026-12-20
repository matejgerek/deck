import SwiftUI

struct AgentLevelBars: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.animationsPaused) private var animationsPaused

    var body: some View {
        if reduceMotion {
            bars(at: .zero)
        } else {
            TimelineView(.animation(minimumInterval: Motion.levelUpdate, paused: animationsPaused)) { context in
                bars(at: context.date.timeIntervalSinceReferenceDate)
            }
        }
    }

    private func bars(at time: Double) -> some View {
        let color = AgentPalette.current(scheme).agent
        return HStack(spacing: Spacing.xxs) {
            ForEach(0 ..< Metrics.agentBars, id: \.self) { index in
                RoundedRectangle(cornerRadius: Radius.bar)
                    .fill(color)
                    .frame(width: Metrics.levelBarWidth, height: Metrics.agentBarFloor + Metrics.agentBarRange * level(index, time))
            }
        }
        .frame(height: Metrics.agentBarsHeight)
        .animation(.linear(duration: Motion.levelUpdate), value: time)
        .accessibilityHidden(true)
    }

    private func level(_ index: Int, _ time: Double) -> CGFloat {
        let bar = Double(index)
        let fast = abs(sin(time * 7 + bar * 1.3))
        let slow = 0.45 + 0.55 * abs(sin(time * 2.3 + bar * 0.7))
        return CGFloat(fast * slow)
    }
}
