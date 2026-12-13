import DeckCore
import Foundation

extension TodayStore {
    public func beginDeadline() {
        guard deadlineMenu == nil, let item = detailItem ?? selectedItem, !item.isDone else { return }
        let current = item.todo.deadline
        let today = currentList?.day ?? Day(now())
        let options = DeadlineOption.allCases
        let selected = options.firstIndex { $0 != .none && $0.day(after: today) == current } ?? 0
        deadlineMenu = DeadlineMenu(todo: item.id, title: item.todo.title, today: today, current: current, selected: selected)
        focus.area = .today
        focus.push(.deadlineMenu)
    }

    public func moveDeadlineSelection(by offset: Int) {
        deadlineMenu?.move(by: offset)
    }

    public func pickDeadline(at index: Int) {
        guard let menu = deadlineMenu, menu.options.indices.contains(index) else { return }
        closeDeadlineMenu(cancelled: false)
        let option = menu.options[index]
        let day = option.day(after: menu.today)
        guard day != menu.current else {
            actions.say(day == nil ? "It has no deadline" : "That's already the deadline")
            return
        }
        edit(
            menu.todo,
            TodoEdit(deadline: day.map(DeadlineChange.set) ?? .clear),
            properties: ["deadline_option": .string(option.activityOption)]
        )
    }

    public func clearDeadline() {
        guard let menu = deadlineMenu, let index = menu.options.firstIndex(of: .none) else { return }
        pickDeadline(at: index)
    }

    public func cancelDeadline() {
        closeDeadlineMenu(cancelled: true)
    }

    func closeDeadlineMenu(cancelled: Bool = true) {
        guard deadlineMenu != nil else { return }
        deadlineMenu = nil
        focus.remove(.deadlineMenu, cancelled: cancelled)
    }
}
