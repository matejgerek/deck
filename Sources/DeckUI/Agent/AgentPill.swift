import DeckState
import SwiftUI

public struct AgentPill: View {
    private let store: AgentStore
    private let onOpen: () -> Void

    public init(store: AgentStore, onOpen: @escaping () -> Void) {
        self.store = store
        self.onOpen = onOpen
    }

    public static func shows(_ phase: AgentPhase) -> Bool {
        switch phase {
        case .thinking, .working, .done, .failed: true
        case .idle, .listening: false
        }
    }

    public var body: some View {
        let colors = MeetingsPalette.dark
        Button(action: onOpen) {
            HStack(spacing: Spacing.l) {
                AgentOrb(color: AgentPalette.dark.agent, pulses: store.shownPhase.isBusy)
                Text(title).lineLimit(1).frame(maxWidth: Metrics.agentPillTextMax)
                if store.changes > 0 {
                    Text(store.changes == 1 ? "1 change" : "\(store.changes) changes")
                        .foregroundStyle(colors.indicatorSubtle)
                }
            }
            .font(TypeScale.agentPill)
            .foregroundStyle(colors.indicatorText)
            .padding(.leading, Spacing.agentPillLeading)
            .padding(.trailing, Spacing.agentPillTrailing)
            .frame(height: Metrics.agentPillHeight)
            .background(colors.indicatorBackground, in: Capsule())
            .overlay { Capsule().strokeBorder(colors.indicatorBorder, lineWidth: Spacing.hairline) }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .fixedSize()
        .environment(\.colorScheme, .dark)
        .accessibilityLabel("\(title). Open Deck")
    }

    private var title: String {
        switch store.shownPhase {
        case .thinking: "Understanding your request"
        case let .working(_, action): action
        case .done: "Done"
        case .failed: "Didn't work"
        case .idle, .listening: ""
        }
    }
}
