import SwiftUI

struct AgentRingTag: View {
    @Environment(\.colorScheme) private var scheme
    var label: String

    var body: some View {
        let palette = Palette.current(scheme)
        let agent = AgentPalette.current(scheme)
        HStack(spacing: Spacing.s) {
            AgentOrb(size: Metrics.agentTagOrb)
            Text(label).lineLimit(1)
        }
        .font(TypeScale.agentTag)
        .foregroundStyle(agent.ink)
        .padding(.leading, Spacing.agentTagLeading)
        .padding(.trailing, Spacing.agentTagTrailing)
        .frame(height: Metrics.agentTagHeight)
        .frame(maxWidth: Metrics.agentTagMaxWidth)
        .fixedSize(horizontal: true, vertical: false)
        .background(palette.popover, in: Capsule())
        .overlay { Capsule().strokeBorder(agent.border, lineWidth: Spacing.hairline) }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
    }
}
