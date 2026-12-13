import DeckCore
import SwiftUI

struct RecentMeetingRow: View {
    @Environment(\.colorScheme) private var scheme
    var meeting: Meeting
    var now: Date
    var isSelected: Bool
    var onOpen: () -> Void

    var body: some View {
        let palette = Palette.current(scheme)
        Button(action: onOpen) {
            Row(isSelected: isSelected) {
                VStack(alignment: .leading, spacing: Spacing.xxs) {
                    Text(meeting.title).font(TypeScale.recentTitle).lineLimit(1)
                    Text(detail).font(TypeScale.meta).foregroundStyle(stateColor(palette)).lineLimit(1)
                }
                Spacer(minLength: .zero)
                Text("Open ↵").font(TypeScale.caption).foregroundStyle(palette.text3)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .agentRing(.meeting(meeting.id))
    }

    private var detail: String {
        switch meeting.state {
        case .recording: "Recording now"
        case .queued: "Waiting to continue · retries on its own"
        case let .processing(step): MeetingFormat.step(step) + "…"
        case .failed: "Processing stopped · open to retry"
        case .ready: MeetingFormat.when(meeting, now: now)
        }
    }

    private func stateColor(_ palette: Palette) -> Color {
        switch meeting.state {
        case .recording: palette.recordText
        case .queued, .processing, .failed: palette.warn
        case .ready: palette.text2
        }
    }
}
