import DeckCore
import DeckState
import SwiftUI

struct AgentRing: ViewModifier {
    @Environment(\.agent) private var agent
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var target: ActivityTarget?

    func body(content: Content) -> some View {
        let label = target.flatMap { agent?.label(on: $0) }
        let palette = AgentPalette.current(scheme)
        let shape = RoundedRectangle(cornerRadius: Radius.row, style: .continuous)
        content
            .background { if label != nil { shape.fill(palette.background) } }
            .overlay { if label != nil { shape.strokeBorder(palette.border, lineWidth: Spacing.hairline) } }
            .background { if label != nil { AgentPulse(shape: shape, period: Motion.agentRing) } }
            .overlay(alignment: .topTrailing) {
                if let label {
                    AgentRingTag(label: label)
                        .padding(.trailing, Spacing.agentTagInset)
                        .offset(y: -Metrics.agentTagRise)
                        .transition(.opacity)
                }
            }
            .zIndex(label == nil ? 0 : 1)
            .animation(reduceMotion ? nil : Motion.easeOut(Motion.agentStateChange), value: label)
    }
}

extension View {
    public func agentRing(_ target: ActivityTarget?) -> some View {
        modifier(AgentRing(target: target))
    }
}
