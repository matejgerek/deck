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
            OptionMenuView(
                header: "Defer “\(menu.title)”",
                options: menu.options,
                selected: menu.selected,
                title: \.title,
                hint: { hint($0, today: menu.today) },
                pick: { store.pickDefer(at: $0) }
            )
        }
    }

    private func hint(_ option: DeferOption, today: Day) -> String {
        if let note = option.note { return note }
        guard let date = option.day(after: today)?.start() else { return "" }
        return BoardFormat.day(date)
    }
}
