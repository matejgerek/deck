import DeckState
import DeckUI
import SwiftUI

struct PillContent: View {
    let recording: RecordingStore
    let triggers: RecordingTriggers
    let focus: FocusModel
    let settings: AppSettings

    var body: some View {
        RecordingPill(recording: recording, triggers: triggers, hotKey: settings.hotKey.label)
            .padding(.top, Spacing.pillTop)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .environment(\.animationsPaused, focus.isPresented || !PillController.shows(recording.phase))
    }
}
