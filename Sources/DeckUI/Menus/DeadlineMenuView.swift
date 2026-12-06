import DeckCore
import DeckState
import SwiftUI

public struct DeadlineMenuView: View {
    private let store: TodayStore

    public init(store: TodayStore) {
        self.store = store
    }

    public var body: some View {
        if let menu = store.deadlineMenu {
            VStack(alignment: .leading, spacing: .zero) {
                MenuHeader(text: "Deadline for “\(menu.title)”")
                ForEach(Array(menu.options.enumerated()), id: \.element) { index, option in
                    MenuOptionRow(
                        number: index + 1,
                        title: option.title,
                        hint: hint(option, menu: menu),
                        isSelected: index == menu.selected
                    ) { store.pickDeadline(at: index) }
                }
            }
            .modifier(FloatingCard(width: Metrics.menuWidth, top: Metrics.menuTop, padding: Spacing.menuPadding))
        }
    }

    private func hint(_ option: DeadlineOption, menu: DeadlineMenu) -> String {
        guard let day = option.day(after: menu.today) else { return menu.current == nil ? "Now" : "⌫" }
        let label = day.start().map(BoardFormat.day) ?? day.description
        return day == menu.current ? "\(label) · now" : label
    }
}
