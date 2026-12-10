import DeckState
import SwiftUI

struct PillCountdown: View {
    var ending: RecordingEnding
    var subtle = MeetingsPalette.dark.indicatorSubtle

    var body: some View {
        TimelineView(.periodic(from: .now, by: Motion.countdownTick)) { context in
            HStack(spacing: Spacing.xs) {
                Text(RecordingText.ending(ending.reason)).fontWeight(.semibold)
                Text("Stopping in").foregroundStyle(subtle)
                Text(MeetingFormat.clock(.seconds(max(0, ending.deadline.timeIntervalSince(context.date)))))
            }
        }
    }
}
