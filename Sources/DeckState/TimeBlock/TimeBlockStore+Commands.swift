import DeckCore
import Foundation

extension TimeBlockStore {
    public func register(in registry: CommandRegistry) {
        let block = Command(
            id: CommandID("today.block"),
            title: "Time-block",
            shortcut: KeyShortcut(.character("b")),
            area: .today,
            showsInHints: true,
            hintTitle: "Block",
            isAvailable: { [weak self] in self?.today.selection != nil },
            perform: { [weak self] in self?.begin() }
        )
        let menuCommands = MenuCommands(
            prefix: "today.block.menu",
            layer: .timeBlockMenu,
            menu: { [weak self] in self?.menu },
            move: { [weak self] in self?.move(by: $0) },
            pick: { [weak self] in self?.pick(at: $0) },
            cancel: { [weak self] in self?.cancel() }
        ).commands
        let detailBlock = Command(
            id: CommandID("today.detail.block"),
            title: "Time-block",
            shortcut: KeyShortcut(.character("b")),
            layer: .todoDetail,
            isAvailable: { [weak self] in self?.today.detail != nil },
            perform: { [weak self] in self?.begin() }
        )
        let gapBlock = Command(
            id: CommandID("schedule.gap.block"),
            title: "Block the selected to-do in this free time",
            shortcut: KeyShortcut(.character("b")),
            area: .schedule,
            showsInHints: true,
            hintTitle: "Block a to-do",
            isAvailable: { [weak self] in self?.schedule.selectedGap != nil },
            perform: { [weak self] in
                guard let self, let gap = self.schedule.selectedGap else { return }
                self.block(into: gap)
            }
        )
        registry.register([block], after: TodayStore.deferCommand)
        registry.register([gapBlock])
        registry.register([detailBlock])
        registry.register(menuCommands)
    }
}
