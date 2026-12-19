import SwiftUI

struct AgentShimmer: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.animationsPaused) private var animationsPaused

    var body: some View {
        GeometryReader { proxy in
            let width = proxy.size.width * Metrics.agentShimmerShare
            if reduceMotion {
                line(width).offset(x: (proxy.size.width - width) / 2)
            } else {
                TimelineView(.animation(minimumInterval: Motion.pulseFrame, paused: animationsPaused)) { context in
                    let progress = Motion.cycle(at: context.date, period: Motion.agentShimmer)
                    line(width).offset(x: -width + progress * (proxy.size.width + width))
                }
            }
        }
        .frame(height: Metrics.agentShimmerHeight)
        .accessibilityHidden(true)
    }

    private func line(_ width: CGFloat) -> some View {
        let color = AgentPalette.current(scheme).agent
        return LinearGradient(colors: [.clear, color, .clear], startPoint: .leading, endPoint: .trailing)
            .frame(width: width)
    }
}
