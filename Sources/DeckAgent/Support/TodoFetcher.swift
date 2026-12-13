import DeckCore
import Foundation

@MainActor
struct TodoFetcher {
    let context: ToolContext

    func todos(_ ids: [TodoID]) async -> [TodoID: Todo] {
        var found: [TodoID: Todo] = [:]
        var missing: [TodoID] = []
        for id in ids {
            if let item = context.stores.todayItem(id) {
                found[id] = item.todo
            } else {
                missing.append(id)
            }
        }
        guard !missing.isEmpty else { return found }
        let library = context.stores.library
        let wanted = missing
        let fetched = (try? await context.stores.read { try await library.todos(matching: TodoQuery(ids: wanted)) }) ?? []
        for todo in fetched { found[todo.id] = todo }
        return found
    }
}
