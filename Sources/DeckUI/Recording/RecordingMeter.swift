import DeckState
import SwiftUI

struct RecordingMeter: View {
    let store: RecordingStore
    let palette: Palette

    var body: some View {
        if let warning = store.warning {
            Text(RecordingText.warning(warning)).font(TypeScale.note).foregroundStyle(palette.warn).lineLimit(1)
        }
        LevelBars(levels: store.levels).frame(maxWidth: .infinity, alignment: .leading)
        RecordingClock(store: store).font(TypeScale.elapsed).foregroundStyle(palette.text)
    }
}
