import DeckState
import SwiftUI

public struct ConsoleBar: View {
    @Environment(\.click) private var click
    @Environment(\.colorScheme) private var scheme
    private let store: PaletteStore
    private let agent: AgentStore?

    public init(store: PaletteStore, agent: AgentStore? = nil) {
        self.store = store
        self.agent = agent
    }

    public var body: some View {
        if let agent, agent.shownPhase != .idle {
            if store.isOpen {
                Color.clear.frame(height: Metrics.consoleHeight)
            } else {
                AgentBar(store: agent)
            }
        } else {
            console
        }
    }

    private var console: some View {
        let palette = Palette.current(scheme)
        return Button {
            click(PaletteStore.openCommand.rawValue) { store.open() }
        } label: {
            HStack(spacing: Spacing.xl) {
                Image(systemName: "magnifyingglass")
                    .font(TypeScale.console)
                    .foregroundStyle(palette.text2)
                    .frame(width: Metrics.paletteIcon)
                Text("Capture a to-do, search, or run a command")
                    .font(TypeScale.console)
                    .foregroundStyle(palette.text2)
                    .frame(maxWidth: .infinity, alignment: .leading)
                Keycap("⌘K")
            }
            .padding(.horizontal, Spacing.paletteHorizontal)
            .frame(height: Metrics.consoleHeight)
            .background(palette.inputBackground, in: RoundedRectangle(cornerRadius: Radius.card))
            .overlay(RoundedRectangle(cornerRadius: Radius.card).strokeBorder(palette.cardBorder, lineWidth: Spacing.hairline))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .opacity(store.isOpen ? 0 : 1)
    }
}
