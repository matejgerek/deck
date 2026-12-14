import DeckCore
import Foundation

extension TodayStore {
    public func copyForAgent(_ id: TodoID) {
        guard let copy = copyContext, let item = currentList?.item(id) else { return }
        copy(item.todo)
        activity.log("todo.copied", target: .todo(id))
        actions.say("Copied for your agent")
    }
}
