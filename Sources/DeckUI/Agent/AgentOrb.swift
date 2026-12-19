import SwiftUI

struct AgentOrb: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.animationsPaused) private var animationsPaused
    var size: CGFloat = Metrics.agentOrb
    var color: Color?
    var pulses = true

    var body: some View {
        let palette = AgentPalette.current(scheme)
        let fill = color ?? palette.agent
        if reduceMotion || !pulses {
            Circle().fill(fill).frame(width: size, height: size)
        } else {
            TimelineView(.animation(minimumInterval: Motion.pulseFrame, paused: animationsPaused)) { context in
                let progress = min(1, Motion.cycle(at: context.date, period: Motion.agentBreathe) / Self.spreadShare)
                let fade = 1 - progress
                let halo = size + 2 * Metrics.agentOrbPulse * size / Metrics.agentOrb * progress
                Circle()
                    .fill(fill)
                    .frame(width: size, height: size)
                    .background {
                        Circle()
                            .fill(palette.ring.opacity(fade))
                            .frame(width: halo, height: halo)
                    }
            }
            .frame(width: size, height: size)
        }
    }

    private static let spreadShare = 0.7
}
