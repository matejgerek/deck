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
            actions.say("Still adding it to Things")
            return
        }
        deferMenu = DeferMenu(todo: item.id, title: item.todo.title, today: currentList?.day ?? Day(now()), selected: 0)
        focus.area = .today
        focus.push(.deferMenu)
    }

    public func moveDeferSelection(by offset: Int) {
        guard let menu = deferMenu else { return }
        let count = menu.options.count
        deferMenu?.selected = (menu.selected + offset + count) % count
    }

    public func pickDefer(at index: Int) {
        guard let menu = deferMenu, menu.options.indices.contains(index) else { return }
        closeDeferMenu()
        deferTodo(menu.todo, to: menu.options[index], today: menu.today)
    }

    public func confirmDefer() {
        guard let menu = deferMenu else { return }
        pickDefer(at: menu.selected)
    }

    public func cancelDefer() {
        guard deferMenu != nil else { return }
        closeDeferMenu()
    }

    private func closeDeferMenu() {
        deferMenu = nil
        if focus.layer == .deferMenu {
            focus.backOut()
        }
    }

    private func deferTodo(_ id: TodoID, to option: DeferOption, today: Day) {
        guard let original = currentList?.item(id)?.todo else { return }
        if option == .evening {
            guard !original.isEvening else {
                actions.say("Already in This Evening")
                return
            }
            perform(.evening, on: id)
            return
        }
        keepPosition(of: id) { hidden.insert(id) }
        actions.done("Moved to \(option.title) in Things") { [weak self] in self?.undoDefer(id, original: original) }
        sendSchedule(option.schedule(after: today), to: id) { [weak self] in
            guard let self else { return }
            self.hidden.remove(id)
            self.actions.failed("Couldn't move it in Things") { [weak self] in self?.deferTodo(id, to: option, today: today) }
        }
    }

    private func undoDefer(_ id: TodoID, original: Todo) {
        hidden.remove(id)
        actions.say("Undone · synced back to Things")
        sendSchedule(original.isEvening ? .evening : .today, to: id) { [weak self] in
            self?.actions.failed("Couldn't move it back in Things") { [weak self] in self?.undoDefer(id, original: original) }
        }
    }

    private func sendSchedule(_ schedule: TodoSchedule, to id: TodoID, onFailure: @escaping @MainActor () -> Void) {
        let provider = provider
        Task { [weak self] in
            guard let self else { return }
            do {
                try await Deadline.run(within: self.timeout) { try await provider.apply(.schedule(schedule), to: id) }
                await self.refresh()
            } catch {
                StateLog.state.error("Moving a to-do failed: \(String(describing: error), privacy: .public)")
                onFailure()
            }
        }
    }
}
