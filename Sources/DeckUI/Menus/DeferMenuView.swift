import DeckCore
import DeckState
import SwiftUI

public struct DeferMenuView: View {
    @Environment(\.click) private var click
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
                pick: { index in click("today.defer.menu.pick\(index + 1)") { store.pickDefer(at: index) } },
                cancel: { click("today.defer.menu.cancel") { store.cancelDefer() } }
            )
        }
    }

    private func hint(_ option: DeferOption, today: Day) -> String {
        if let note = option.note { return note }
        guard let date = option.day(after: today)?.start() else { return "" }
        return BoardFormat.day(date)
    }
}
