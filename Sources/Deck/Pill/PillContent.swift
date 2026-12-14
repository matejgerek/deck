import DeckState
import DeckUI
import SwiftUI

struct PillContent: View {
    @Environment(\.colorScheme) private var scheme
    let recording: RecordingStore
    let triggers: RecordingTriggers
    let settings: AppSettings

    var body: some View {
        RecordingPill(recording: recording, triggers: triggers, hotKey: settings.hotKey.label)
            .padding(.top, Spacing.pillTop)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .environment(\.palette, Palette.current(scheme))
    }
}
