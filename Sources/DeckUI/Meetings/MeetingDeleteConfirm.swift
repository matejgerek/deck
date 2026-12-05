import DeckState
import SwiftUI

public struct MeetingDeleteConfirm: View {
    @Environment(\.colorScheme) private var scheme
    private let store: MeetingPanelStore

    public init(store: MeetingPanelStore) {
        self.store = store
    }

    public var body: some View {
        if store.isConfirmingDelete {
            let palette = Palette.current(scheme)
            VStack(alignment: .leading, spacing: Spacing.m) {
                Text("Delete this meeting?")
                    .font(TypeScale.panelTitle)
                    .foregroundStyle(palette.text)
                Text("The recording, transcript and summary move to the Trash. To-dos already added to Things stay there.")
                    .font(TypeScale.note)
                    .foregroundStyle(palette.text2)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: Spacing.m) {
                    Spacer()
                    MeetingButton(title: "Cancel", key: "esc") { store.cancelDelete() }
                    MeetingButton(title: "Delete", key: "↩", style: .record) { store.confirmDelete() }
                }
                .padding(.top, Spacing.m)
            }
            .modifier(FloatingCard(width: Metrics.confirmWidth, top: Metrics.menuTop, padding: Spacing.menuPadding))
        }
    }
}
