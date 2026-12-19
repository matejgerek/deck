import DeckState
import SwiftUI

public struct MeetingDeleteConfirm: View {
    @Environment(\.click) private var click
    @Environment(\.colorScheme) private var scheme
    private let store: MeetingPanelStore

    public init(store: MeetingPanelStore) {
        self.store = store
    }

    private var message: String {
        let base = "The recording, transcript and summary move to the Trash. To-dos already added to Things stay there."
        return store.deleteStopsProcessing ? "Processing stops. " + base : base
    }

    public var body: some View {
        if store.isConfirmingDelete {
            let palette = Palette.current(scheme)
            VStack(alignment: .leading, spacing: Spacing.m) {
                Text("Delete this meeting?")
                    .font(TypeScale.panelTitle)
                    .foregroundStyle(palette.text)
                Text(message)
                    .font(TypeScale.note)
                    .foregroundStyle(palette.text2)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: Spacing.m) {
                    Spacer()
                    MeetingButton(title: "Cancel", key: "esc") { click("panel.delete.cancel") { store.cancelDelete() } }
                    MeetingButton(title: "Delete", key: "↩", style: .record) { click("panel.delete.confirm") { store.confirmDelete() } }
                }
                .padding(.top, Spacing.m)
            }
            .modifier(FloatingCard(width: Metrics.confirmWidth, top: Metrics.menuTop, padding: Spacing.menuPadding) {
                click("panel.delete.cancel") { store.cancelDelete() }
            })
        }
    }
}
