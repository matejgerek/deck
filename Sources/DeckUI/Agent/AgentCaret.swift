import SwiftUI

struct AgentCaret: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.animationsPaused) private var animationsPaused

    var body: some View {
        if reduceMotion {
            caret
        } else {
            TimelineView(TickSchedule(interval: Motion.agentCaret / 2, paused: animationsPaused)) { context in
                caret.opacity(Motion.cycle(at: context.date, period: Motion.agentCaret) < 0.5 ? 1 : 0)
            }
        }
    }

    private var caret: some View {
        Rectangle()
            .fill(AgentPalette.current(scheme).agent)
            .frame(width: Metrics.agentCaretWidth, height: Metrics.agentCaretHeight)
    }
}
