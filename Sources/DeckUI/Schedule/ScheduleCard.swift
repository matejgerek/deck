import DeckCore
import DeckState
import SwiftUI

public struct ScheduleCard: View {
    @Environment(\.colorScheme) private var scheme
    private let store: ScheduleStore

    public init(store: ScheduleStore) {
        self.store = store
    }

    public var body: some View {
        Card("Schedule") {
            switch store.state {
            case let .content(day):
                list(day)
            case let .degraded(day, reason):
                CardMessage(text: reason)
                list(day)
            case let .empty(reason):
                CardMessage(text: reason)
            case let .unavailable(reason, fix):
                CardMessage(text: reason, fix: fix)
            }
        }
    }

    private func list(_ day: ScheduleDay) -> some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: .zero) {
                ForEach(day.events) { event in
                    EventRow(
                        event: event,
                        color: day.calendars[event.calendar].map { Color($0.color) } ?? Palette.current(scheme).text3,
                        now: day.now
                    )
                }
            }
        }
        .scrollIndicators(.never)
    }
}
