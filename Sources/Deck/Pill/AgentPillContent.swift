import DeckState
import DeckUI
import SwiftUI

struct AgentPillContent: View {
    let store: AgentStore
    let focus: FocusModel
    let open: () -> Void
    let resized: (CGSize) -> Void

    var body: some View {
        AgentPill(store: store, onOpen: open)
            .fixedSize()
            .onGeometryChange(for: CGSize.self) { $0.size } action: { resized($0) }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .environment(\.animationsPaused, focus.isPresented || !AgentPill.shows(store.shownPhase))
    }
}
