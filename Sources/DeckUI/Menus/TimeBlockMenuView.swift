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
                header: "Time-block “\(menu.title)” (\(BoardFormat.length(menu.minutes))) on \(menu.calendar.title)",
                options: menu.slots,
                selected: menu.selected,
                titleFont: TypeScale.menuSlot,
                title: { "\(DeckFormat.time($0.start)) – \(DeckFormat.time($0.end))" },
                hint: { "\(BoardFormat.length($0.minutes)) free" },
                pick: { index in click("today.block.menu.pick\(index + 1)") { store.pick(at: index) } }
            )
        }
    }
}
