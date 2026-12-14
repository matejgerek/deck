import DeckCore
import Foundation

extension TodayStore {
    public func beginDefer() {
        guard deferMenu == nil, editing == nil, let item = selectedItem else { return }
        guard !item.isDone else {
            actions.say("That to-do is already done")
            return
        }
        guard !isAwaitingCreation(item.id) else {
            actions.say("Still adding it")
            return
        }
        deferMenu = DeferMenu(
            todo: item.id, title: item.todo.title, today: currentList?.day ?? Day(now()), selected: 0, inNow: item.todo.isInToday
        )
        focus.area = .today
        focus.push(.deferMenu)
    }

    public func moveDeferSelection(by offset: Int) {
        deferMenu?.move(by: offset)
    }

    public func pickDefer(at index: Int) {
        guard let menu = deferMenu, menu.options.indices.contains(index) else { return }
        closeDeferMenu(cancelled: false)
        let option = menu.options[index]
        schedule(menu.todo, to: option.schedule(after: menu.today), label: option.title, option: option.activityOption)
        closeDetailIfGone()
    }

    public func cancelDefer() {
        guard deferMenu != nil else { return }
        closeDeferMenu(cancelled: true)
    }

    private func closeDeferMenu(cancelled: Bool) {
        deferMenu = nil
        focus.remove(.deferMenu, cancelled: cancelled)
    }
}
