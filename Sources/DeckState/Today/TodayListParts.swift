import DeckCore
import Foundation

struct TodayListParts {
    var overrides: [TodoID: OptimisticOverride<TodoChange>] = [:]
    var created: [LocalTodo] = []
    var hidden: Set<TodoID> = []
    var lingering: Set<TodoID> = []
    var fresh: Set<TodoID> = []
    var areas: Set<AreaID>?
    var showsNoArea = true
    var areaOf: (ProjectID) -> AreaID? = { _ in nil }
    var moment = Date()

    func isInScope(_ todo: Todo) -> Bool {
        let area = todo.areaID ?? todo.projectID.flatMap(areaOf)
        guard let area else { return showsNoArea }
        return areas?.contains(area) ?? true
    }
}
