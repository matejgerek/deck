import DeckCore
import DeckState
import SwiftUI

public struct NowCard: View {
    @Environment(\.colorScheme) private var scheme
    private let schedule: ScheduleStore
    private let today: TodayStore?

    public init(schedule: ScheduleStore, today: TodayStore? = nil) {
        self.schedule = schedule
        self.today = today
    }

    public var body: some View {
        if let status = schedule.nowStatus {
            Card(title(status)) {
                Text(accessory(status))
            } content: {
                HStack(alignment: .center, spacing: Spacing.ringGap) {
                    ring(status)
                    NowDetails(status: status, openCount: today?.currentList?.openCount, joinKey: joinKey(status)) {
                        schedule.join($0)
                    }
                }
                .padding(.horizontal, Spacing.l)
                .padding(.top, Spacing.xxs)
                .padding(.bottom, Spacing.l)
            }
        }
    }

    private func joinKey(_ status: NowStatus) -> String? {
        let id: EventID? = switch status {
        case let .inMeeting(entry, _, _): entry.id
        case let .free(next, _): next.id
        case .clear: nil
        }
        return schedule.isFocused && id != nil && schedule.selection == id ? "O" : nil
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
