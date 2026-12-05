import DeckCore
import DeckState
import SwiftUI

public struct TodayCard: View {
    @Environment(\.colorScheme) private var scheme
    private let store: TodayStore

    public init(store: TodayStore) {
        self.store = store
    }

    public var body: some View {
        Card("Today") {
            if let snapshot {
                Text("\(snapshot.today.count + snapshot.evening.count) open")
            }
        } content: {
            switch store.state {
            case let .content(snapshot):
                list(snapshot)
            case let .degraded(snapshot, reason):
                CardMessage(text: reason)
                list(snapshot)
            case let .empty(reason):
                CardMessage(text: reason)
            case let .unavailable(reason, fix):
                CardMessage(text: reason, fix: fix)
            }
        }
    }

    private var snapshot: TodaySnapshot? {
        switch store.state {
        case let .content(snapshot), let .degraded(snapshot, _): snapshot
        case .empty, .unavailable: nil
        }
    }

    private func list(_ snapshot: TodaySnapshot) -> some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: .zero) {
                ForEach(snapshot.today) { TodoRow(todo: $0, today: snapshot.day) }
                section("This Evening", snapshot.evening, day: snapshot.day)
                section("Done", snapshot.done, day: snapshot.day)
            }
        }
        .scrollIndicators(.never)
    }

    @ViewBuilder
    private func section(_ title: String, _ todos: [Todo], day: Day) -> some View {
        if !todos.isEmpty {
            Text(title.uppercased())
                .font(TypeScale.label)
                .tracking(TypeScale.labelTracking)
                .foregroundStyle(Palette.current(scheme).text3)
                .padding(.horizontal, Spacing.xl)
                .padding(.top, Spacing.xl)
                .padding(.bottom, Spacing.xs)
            ForEach(todos) { TodoRow(todo: $0, today: day) }
        }
    }
}
