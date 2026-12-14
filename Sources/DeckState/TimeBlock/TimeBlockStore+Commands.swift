import DeckCore
import Foundation

extension TimeBlockStore {
    public func register(in registry: CommandRegistry) {
        var block = Command.key(
            "today.block", "Time-block", .character("b"), area: .today, hint: true,
            when: { [weak self] in self?.today.selection != nil }, perform: { [weak self] in self?.begin() }
        )
        block.hintTitle = "Block"
        var gapBlock = Command.key(
            "schedule.gap.block", "Block the selected to-do in this free time", .character("b"),
            area: .schedule, hint: true, when: { [weak self] in self?.schedule.selectedGap != nil },
            perform: { [weak self] in if let self, let gap = self.schedule.selectedGap { self.block(into: gap) } }
        )
        gapBlock.hintTitle = "Block a to-do"
        registry.register([block], after: TodayStore.deferCommand)
        registry.register([
            gapBlock,
            .key("today.detail.block", "Time-block", .character("b"), layer: .todoDetail,
                 when: { [weak self] in self?.today.detail != nil }, perform: { [weak self] in self?.begin() }),
        ] + MenuCommands(
            prefix: "today.block.menu", layer: .timeBlockMenu,
            menu: { [weak self] in self?.menu },
            move: { [weak self] in self?.move(by: $0) },
            pick: { [weak self] in self?.pick(at: $0) },
            cancel: { [weak self] in self?.cancel() }
        ).commands)
    }
}
