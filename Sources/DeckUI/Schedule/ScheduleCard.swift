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
            earlierToggle
        } content: {
            switch store.state {
            case .content:
                list
            case let .degraded(_, reason):
                CardMessage(text: reason)
                list
            case let .empty(reason):
                CardMessage(text: reason)
            case let .unavailable(reason, fix):
                CardMessage(text: reason, fix: fix) { store.reload() }
            }
        }
    }

    @ViewBuilder
    private var earlierToggle: some View {
        if let agenda = store.agenda {
            if agenda.earlierCount > 0 {
                link("\(agenda.earlierCount) earlier")
            } else if store.showsEarlier, agenda.hasPast {
                link("Hide earlier")
            }
        }
    }

    private func link(_ title: String) -> some View {
        Button(title) { store.toggleEarlier() }
            .buttonStyle(.plain)
            .font(TypeScale.link)
            .foregroundStyle(Palette.current(scheme).text2)
    }

    @ViewBuilder
    private var list: some View {
        if let agenda = store.agenda {
            ScrollViewReader { proxy in
                FitScrollView {
                    LazyVStack(alignment: .leading, spacing: .zero) {
                        ForEach(agenda.entries) { entry in
                            if agenda.nowLineBefore == entry.id {
                                NowLine(now: agenda.now)
                            }
                            EventRow(entry: entry, isSelected: store.isFocused && store.selection == entry.id)
                                .id(entry.id)
                                .onTapGesture { store.select(entry.id) }
                        }
                        if agenda.showsNowLineAtEnd {
                            NowLine(now: agenda.now)
                        }
                        if !agenda.hasUpcoming {
                            Text("Nothing else scheduled today.")
                                .font(TypeScale.body)
                                .foregroundStyle(Palette.current(scheme).text2)
                                .padding(.horizontal, Spacing.xl)
                                .padding(.top, Spacing.l)
                                .padding(.bottom, Spacing.xl)
                        }
                    }
                    .animation(.easeOut(duration: Motion.rowChange), value: agenda.entries)
                }
                .onChange(of: store.selection) { _, id in
                    guard let id else { return }
                    withAnimation(.easeOut(duration: Motion.selection)) { proxy.scrollTo(id) }
                }
            }
        }
    }
}
