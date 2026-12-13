import DeckCore
import DeckState
import SwiftUI

public struct TimeBlockMenuView: View {
    @Environment(\.click) private var click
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
                pick: { index in click("today.block.menu.pick\(index + 1)") { store.pick(at: index) } }
            )
        }
    }

    private func hint(_ slot: FreeSlot, in menu: TimeBlockMenu) -> String {
        let free = "\(BoardFormat.estimate(slot.minutes)) free"
        return menu.fits(slot) ? free : "\(free) · too short"
    }
}
