import SwiftUI

struct AgentCaret: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if reduceMotion {
            caret
        } else {
            TimelineView(.periodic(from: .now, by: Motion.agentCaret / 2)) { context in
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
