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
            VStack(alignment: .leading, spacing: .zero) {
                MenuHeader(text: "Time-block “\(menu.title)” (\(BoardFormat.estimate(menu.minutes))) on \(menu.calendar.title)")
                ForEach(Array(menu.slots.enumerated()), id: \.element) { index, slot in
                    MenuOptionRow(
                        number: index + 1,
                        title: "\(DeckFormat.time(slot.start)) – \(DeckFormat.time(slot.end))",
                        hint: hint(slot, in: menu),
                        titleFont: TypeScale.menuSlot,
                        isSelected: index == menu.selected
                    ) { store.pick(at: index) }
                }
            }
            .modifier(FloatingCard(width: Metrics.menuWidth, top: Metrics.menuTop, padding: Spacing.menuPadding))
        }
    }

    private func hint(_ slot: FreeSlot, in menu: TimeBlockMenu) -> String {
        let free = "\(BoardFormat.estimate(slot.minutes)) free"
        return menu.fits(slot) ? free : "\(free) · too short"
    }
}
