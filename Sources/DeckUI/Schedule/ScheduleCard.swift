import DeckCore
import DeckState
import SwiftUI

public struct ScheduleCard: View {
    @Environment(\.click) private var click
    @Environment(\.colorScheme) private var scheme
    private let store: ScheduleStore

    public init(store: ScheduleStore) {
        self.store = store
    }

    public var body: some View {
        let agenda = store.shownAgenda
        Card("Schedule", isPrimary: isUnavailable) {
            HStack(spacing: Spacing.m) {
                earlierToggle(agenda)
                DaySwitch(showsTomorrow: store.showsTomorrow) { tomorrow in
                    if store.showsTomorrow != tomorrow { click("schedule.day") { store.toggleDay() } }
                }
            }
        } content: {
            if store.showsTomorrow {
                tomorrow(agenda)
            } else {
                today(agenda)
            }
        }
    }

    private var isUnavailable: Bool {
        if case .unavailable = store.state { return true }
        return false
    }

    @ViewBuilder
    private func today(_ agenda: ScheduleAgenda?) -> some View {
        switch store.state {
        case .content:
            list(agenda)
        case let .degraded(_, reason):
            CardMessage(text: reason)
            list(agenda)
        case let .empty(reason):
            CardMessage(text: reason)
        case let .unavailable(reason, fix):
            CardMessage(text: reason, fix: fix) { click("board.refresh") { store.reload() } }
        }
    }

    @ViewBuilder
    private func tomorrow(_ agenda: ScheduleAgenda?) -> some View {
        if let day = store.tomorrow {
            if day.events.isEmpty {
                CardMessage(text: "Nothing scheduled tomorrow")
            } else {
                list(agenda)
            }
        } else {
            CardMessage(text: "Couldn't load tomorrow")
        }
    }

    @ViewBuilder
    private func earlierToggle(_ agenda: ScheduleAgenda?) -> some View {
        if !store.showsTomorrow, let agenda {
            if agenda.earlierCount > 0 {
                link("\(agenda.earlierCount) earlier")
            } else if store.showsEarlier, agenda.hasPast {
                link("Hide earlier")
            }
        }
    }

    private func link(_ title: String) -> some View {
        Button(title) { click("schedule.earlier") { store.toggleEarlier() } }
            .buttonStyle(.plain)
            .font(TypeScale.link)
            .foregroundStyle(Palette.current(scheme).text2)
    }

    @ViewBuilder
    private func list(_ agenda: ScheduleAgenda?) -> some View {
        if let agenda {
            let selected = store.selectedRowID(in: agenda)
            ScrollViewReader { proxy in
                FitScrollView {
                    LazyVStack(alignment: .leading, spacing: .zero) {
                        ForEach(agenda.rows) { row in
                            if agenda.nowLineBefore == row.id {
                                NowLine(now: agenda.now)
                            }
                            rowView(row, selected: selected)
                                .id(row.id)
                                .onTapGesture { click("schedule.select") { store.select(row: row.id) } }
                                .accessibilityAddTraits(selected == row.id ? [.isButton, .isSelected] : .isButton)
                                .accessibilityAction { click("schedule.select") { store.select(row: row.id) } }
                        }
                        if agenda.showsNowLineAtEnd {
                            NowLine(now: agenda.now)
                        }
                        if !store.showsTomorrow, !agenda.hasUpcoming {
                            Text("Nothing else scheduled today.")
                                .font(TypeScale.body)
                                .foregroundStyle(Palette.current(scheme).text2)
                                .padding(.horizontal, Spacing.xl)
                                .padding(.top, Spacing.l)
                                .padding(.bottom, Spacing.xl)
                        }
                    }
                }
                .onChange(of: selected) { _, id in
                    guard let id else { return }
                    proxy.scrollTo(id)
                }
            }
        }
    }

    @ViewBuilder
    private func rowView(_ row: ScheduleRow, selected: ScheduleRowID?) -> some View {
        switch row {
        case let .event(entry):
            EventRow(entry: entry, isSelected: selected == row.id)
        case let .gap(gap):
            GapRow(gap: gap, isSelected: selected == row.id)
        }
    }
}
