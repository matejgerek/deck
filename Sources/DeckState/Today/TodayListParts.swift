import DeckCore
import Foundation

struct TodayListParts {
    var overrides: [TodoID: TodoOverride] = [:]
    var created: [LocalTodo] = []
    var hidden: Set<TodoID> = []
    var lingering: Set<TodoID> = []
    var fresh: Set<TodoID> = []
    var areas: Set<AreaID>?
    var areaOf: (ProjectID) -> AreaID? = { _ in nil }
    var moment = Date()

    func isInScope(_ todo: Todo) -> Bool {
        guard let areas else { return true }
        if let area = todo.areaID { return areas.contains(area) }
        if let project = todo.projectID { return areaOf(project).map(areas.contains) ?? false }
        return true
    }
}
