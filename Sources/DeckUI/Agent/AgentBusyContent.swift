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
                .transition(insertion)
        }
        .frame(maxWidth: Metrics.agentActionMax, alignment: .leading)
        .fixedSize(horizontal: true, vertical: false)
        .clipped()
        .animation(reduceMotion ? nil : Motion.easeOut(Motion.agentTick), value: action)
        .accessibilityLabel(action)
        Keycap("esc")
    }

    private var insertion: AnyTransition {
        guard !reduceMotion else { return .identity }
        return .asymmetric(insertion: .opacity.combined(with: .offset(y: Metrics.agentTickRise)), removal: .identity)
    }
}
