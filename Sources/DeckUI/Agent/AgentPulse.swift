import SwiftUI

struct AgentPulse<S: InsettableShape>: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.animationsPaused) private var animationsPaused
    var shape: S
    var period: Double

    var body: some View {
        let color = AgentPalette.current(scheme).ring
        if reduceMotion {
            halo(Metrics.agentRingSpread / 2, color)
        } else {
            TimelineView(.animation(minimumInterval: Motion.pulseFrame, paused: animationsPaused)) { context in
                halo(Metrics.agentRingSpread * Motion.wave(at: context.date, period: period), color)
            }
        }
    }

    private func halo(_ spread: CGFloat, _ color: Color) -> some View {
        shape
            .inset(by: -spread)
            .strokeBorder(color, lineWidth: spread)
            .allowsHitTesting(false)
    }
}
