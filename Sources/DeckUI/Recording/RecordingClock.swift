import DeckState
import SwiftUI

struct RecordingClock: View {
    let store: RecordingStore

    var body: some View {
        Text(MeetingFormat.clock(store.status.elapsed))
    }
}
