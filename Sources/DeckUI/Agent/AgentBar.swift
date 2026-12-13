import DeckState
import SwiftUI

public struct AgentBar: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let store: AgentStore

    public init(store: AgentStore) {
        self.store = store
    }

    public var body: some View {
        let phase = store.shownPhase
        let palette = Palette.current(scheme)
        let agent = AgentPalette.current(scheme)
        let shape = RoundedRectangle(cornerRadius: Radius.card, style: .continuous)
        HStack(spacing: Spacing.xl) {
            content(phase)
        }
        .padding(.leading, Spacing.agentBarLeading)
        .padding(.trailing, Spacing.agentBarTrailing)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: Metrics.consoleHeight)
        .overlay(alignment: .bottom) {
            if case .thinking = phase {
                AgentShimmer()
            } else if case .working = phase {
                AgentShimmer()
            }
        }
        .background(palette.popover, in: shape)
        .clipShape(shape)
        .overlay { shape.strokeBorder(border(phase, palette, agent), lineWidth: Spacing.hairline) }
        .background { if phase.isBusy { AgentPulse(shape: shape, period: Motion.agentBarRing) } }
        .animation(reduceMotion ? nil : Motion.easeOut(Motion.agentStateChange), value: kind(phase))
    }

    @ViewBuilder
    private func content(_ phase: AgentPhase) -> some View {
        switch phase {
        case let .listening(partial):
            AgentListeningContent(partial: partial)
        case let .thinking(request):
            AgentBusyContent(request: request, action: "Understanding your request")
        case let .working(request, action):
            AgentBusyContent(request: request, action: action)
        case let .done(summary):
            AgentResultContent(head: summary.head, text: summary.text, note: summary.note, isDone: true, store: store)
        case let .failed(message, _):
            AgentResultContent(head: nil, text: message, note: nil, isDone: false, store: store)
        case .idle:
            EmptyView()
        }
    }

    private func border(_ phase: AgentPhase, _ palette: Palette, _ agent: AgentPalette) -> Color {
        if case .failed = phase { return palette.cardBorder }
        return agent.border
    }

    private func kind(_ phase: AgentPhase) -> Int {
        switch phase {
        case .idle: 0
        case .listening: 1
        case .thinking, .working: 2
        case .done: 3
        case .failed: 4
        }
    }
}
