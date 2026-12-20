import DeckCore
import DeckState
import SwiftUI

public struct DeadlineMenuView: View {
    @Environment(\.click) private var click
    private let store: TodayStore

    public init(store: TodayStore) {
        self.store = store
    }

    public var body: some View {
        if let menu = store.deadlineMenu {
            OptionMenuView(
                header: "Deadline for “\(menu.title)”",
                options: menu.options,
                selected: menu.selected,
                title: \.title,
                hint: { hint($0, menu: menu) },
                pick: { index in click("today.deadline.menu.pick\(index + 1)") { store.pickDeadline(at: index) } },
                cancel: { click("today.deadline.menu.cancel") { store.cancelDeadline() } }
            )
        }
    }

    private func hint(_ option: DeadlineOption, menu: DeadlineMenu) -> String {
        guard let day = option.day(after: menu.today) else { return menu.current == nil ? "Now" : "⌫" }
        let label = day.start().map(BoardFormat.day) ?? day.description
        return day == menu.current ? "\(label) · now" : label
    }
}
