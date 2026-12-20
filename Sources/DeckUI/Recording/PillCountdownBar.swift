import DeckState
import SwiftUI

struct PillCountdownBar: View {
    @Environment(\.animationsPaused) private var animationsPaused
    var ending: RecordingEnding

    var body: some View {
        TimelineView(TickSchedule(interval: Motion.countdownTick, paused: animationsPaused)) { context in
            GeometryReader { proxy in
                Rectangle()
                    .fill(Palette.dark.warn)
                    .frame(width: proxy.size.width * share(at: context.date))
            }
        }
        .frame(height: Metrics.pillCountdown)
        .background(Palette.dark.divider)
    }

    private func share(at date: Date) -> CGFloat {
        let total = Double(ending.length.components.seconds)
        guard total > 0 else { return .zero }
        return CGFloat(min(1, max(0, ending.deadline.timeIntervalSince(date) / total)))
    }
}
