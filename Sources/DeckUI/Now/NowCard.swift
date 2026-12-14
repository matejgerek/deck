import DeckCore
import DeckState
import SwiftUI

public struct NowCard: View {
    @Environment(\.click) private var click
    @Environment(\.colorScheme) private var scheme
    private let schedule: ScheduleStore
    private let joiner: MeetingJoiner

    public init(schedule: ScheduleStore, joiner: MeetingJoiner) {
        self.schedule = schedule
        self.joiner = joiner
    }

    public var body: some View {
        if schedule.nowStatus == .clear {
            Card(title(.clear), isPrimary: true) {
                Text(accessory(.clear))
            } content: {
                EmptyView()
            }
        } else if let status = schedule.nowStatus {
            Card(title(status), isPrimary: true) {
                Text(accessory(status))
            } content: {
                HStack(alignment: .center, spacing: Spacing.ringGap) {
                    ring(status)
                    NowDetails(status: status, joinHint: joinHint(status)) {
                        JoinHintLine(
                            hint: $0,
                            join: { click("board.join") { joiner.join() } },
                            joinAndRecord: { click("board.joinAndRecord") { joiner.joinAndRecord() } },
                            stop: { click("recording.stop") { joiner.stopRecording() } }
                        )
                    }
                }
                .padding(.horizontal, Spacing.l)
                .padding(.top, Spacing.xxs)
                .padding(.bottom, Spacing.l)
            }
        }
    }

    private func joinHint(_ status: NowStatus) -> JoinHint? {
        let shown: ScheduleEntry
        let isSoon: Bool
        switch status {
        case let .inMeeting(entry, _, _):
            shown = entry
            isSoon = true
        case let .free(next, minutes):
            shown = next
            isSoon = minutes <= Metrics.joinSoonMinutes
        case .clear:
            return nil
        }
        guard joiner.target?.id == shown.id else { return nil }
        return joiner.isRecording(shown.id) ? .recording : .join(isSoon: isSoon)
    }

    private func title(_ status: NowStatus) -> String {
        if case .inMeeting = status { return "In a meeting" }
        return "Free time"
    }

    private func accessory(_ status: NowStatus) -> String {
        switch status {
        case let .inMeeting(entry, _, _): BoardFormat.range(entry.event)
        case let .free(next, _): "until \(DeckFormat.time(next.event.start))"
        case .clear: "rest of the day"
        }
    }

    private func ring(_ status: NowStatus) -> some View {
        let palette = Palette.current(scheme)
        let value: NowStatusValue
        let color: Color
        switch status {
        case let .inMeeting(entry, left, _):
            value = .minutesLeft(left)
            color = entry.color.map { Color($0) } ?? palette.accent
        case let .free(_, minutes):
            value = .minutesFree(minutes)
            color = palette.accent
        case .clear:
            value = .restOfDay
            color = palette.accent
        }
        let label = BoardFormat.ringValue(value)
        return ProgressRing(progress: status.progress, color: color, number: label.number, unit: label.unit)
    }
}
