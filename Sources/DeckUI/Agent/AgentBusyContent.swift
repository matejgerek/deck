import SwiftUI

struct AgentBusyContent: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var request: String
    var action: String

    var body: some View {
        let palette = Palette.current(scheme)
        AgentOrb()
        Text("“\(request)”")
            .font(TypeScale.agentRequest)
            .foregroundStyle(palette.text2)
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
        Rectangle()
            .fill(palette.divider)
            .frame(width: Spacing.hairline, height: Metrics.agentDividerHeight)
        ZStack(alignment: .leading) {
            Text(action)
                .font(TypeScale.agentAction)
                .foregroundStyle(AgentPalette.current(scheme).ink)
                .lineLimit(1)
                .id(action)
                .transition(step)
        }
        .frame(maxWidth: Metrics.agentActionMax, alignment: .leading)
        .fixedSize(horizontal: true, vertical: false)
        .clipped()
        .animation(Motion.easeOut(Motion.agentTick), value: action)
        .accessibilityLabel(action)
        Keycap("esc")
    }

    private var step: AnyTransition {
        guard !reduceMotion else { return .opacity }
        return .asymmetric(
            insertion: .opacity.combined(with: .offset(y: Metrics.agentTickRise)),
            removal: .opacity.combined(with: .offset(y: -Metrics.agentTickRise))
        )
    }
}
