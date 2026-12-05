import DeckCore
import DeckState
import SwiftUI

public struct DeferMenuView: View {
    private let store: TodayStore

    public init(store: TodayStore) {
        self.store = store
    }

    public var body: some View {
        if let menu = store.deferMenu {
            VStack(alignment: .leading, spacing: .zero) {
                MenuHeader(text: "Defer “\(menu.title)”")
                ForEach(Array(menu.options.enumerated()), id: \.element) { index, option in
                    MenuOptionRow(
                        number: index + 1,
                        title: option.title,
                        hint: hint(option, today: menu.today),
                        isSelected: index == menu.selected
                    ) { store.pickDefer(at: index) }
                }
            }
            .modifier(FloatingCard(width: Metrics.menuWidth, top: Metrics.menuTop, padding: Spacing.menuPadding))
        }
    }

    private func hint(_ option: DeferOption, today: Day) -> String {
        if let note = option.note { return note }
        guard let date = option.day(after: today)?.start() else { return "" }
        return BoardFormat.day(date)
    }
}
