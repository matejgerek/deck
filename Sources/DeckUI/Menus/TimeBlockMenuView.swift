import DeckCore
import DeckState
import SwiftUI

public struct TimeBlockMenuView: View {
    private let store: TimeBlockStore

    public init(store: TimeBlockStore) {
        self.store = store
    }

    public var body: some View {
        if let menu = store.menu {
            OptionMenuView(
                header: "Time-block “\(menu.title)” (\(BoardFormat.estimate(menu.minutes))) on \(menu.calendar.title)",
                options: menu.slots,
                selected: menu.selected,
                titleFont: TypeScale.menuSlot,
                title: { "\(DeckFormat.time($0.start)) – \(DeckFormat.time($0.end))" },
                hint: { hint($0, in: menu) },
                pick: { store.pick(at: $0) }
            )
        }
    }

    private func hint(_ slot: FreeSlot, in menu: TimeBlockMenu) -> String {
        let free = "\(BoardFormat.estimate(slot.minutes)) free"
        return menu.fits(slot) ? free : "\(free) · too short"
    }
}
