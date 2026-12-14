import DeckCore
import Foundation

extension TodayStore {
    func intentProperties(_ item: TodayItem, change: TodoChange) -> [String: ActivityValue] {
        var properties = positionProperties(item)
        switch change {
        case .complete:
            properties["list"] = item.todo.isEvening ? "evening" : "today"
            properties["overdue"] = .bool(item.todo.deadline.map { $0 < (currentList?.day ?? Day(now())) } ?? false)
            properties["from"] = detail?.todo == item.id ? "detail" : "list"
            if let minutes = item.estimateMinutes { properties["estimate_min"] = .int(minutes) }
        case .evening:
            properties["to"] = "evening"
        case .today, .intoNow:
            properties["to"] = "today"
        case .outOfNow:
            properties["to"] = "anytime"
        case let .move(place, _):
            switch place {
            case .noProjectOrArea:
                properties["to"] = "none"
            case let .area(id):
                properties["to"] = "area"
                properties["area_id"] = .string(id.rawValue)
            case let .project(id, heading):
                properties["to"] = "project"
                properties["project_id"] = .string(id.rawValue)
                if let heading { properties["heading_id"] = .string(heading.rawValue) }
            }
        case let .edit(edit):
            let fields = edit.fields
            properties["field"] = .string(fields.count == 1 ? fields[0] : "multiple")
        case .reopen, .cancel:
            break
        }
        return properties
    }

    func positionProperties(_ item: TodayItem) -> [String: ActivityValue] {
        var properties: [String: ActivityValue] = ["has_deadline": .bool(item.todo.deadline != nil)]
        if let list = currentList, let index = list.open.firstIndex(where: { $0.id == item.id }) {
            properties["position"] = .int(index + 1)
        }
        if let projectID = item.todo.projectID { properties["project_id"] = .string(projectID.rawValue) }
        if let areaID = item.todo.areaID { properties["area_id"] = .string(areaID.rawValue) }
        return properties
    }

    func logSettled(
        _ mutation: TodoMutation,
        on id: TodoID,
        corr: String?,
        started: Date,
        result: Result<TodoWriteReport, any Error>
    ) {
        let elapsed = activity.milliseconds(since: started)
        var properties: [String: ActivityValue] = ["mutation": .string(mutation.activityName)]
        let outcome: ActivityOutcome
        switch result {
        case let .success(report):
            outcome = .ok
            properties["path"] = .string(report.path.rawValue)
            properties["attempts"] = .int(report.attempts)
            properties["confirm_ms"] = .int(Int(report.confirmTime.timeInterval * 1000))
        case let .failure(error):
            outcome = ActivityError.outcome(error)
            properties["error"] = .string(ActivityError.code(error))
        }
        activity.log("todo.write_settled", .attention, target: .todo(id), outcome: outcome, ms: elapsed, corr: corr, p: properties)
    }

    var focusedItem: FocusedItem? {
        guard let item = selectedItem else { return nil }
        return FocusedItem(.todo(item.id), title: item.todo.title)
    }

    func detailClosed(_ detail: TodoDetail) {
        guard let opened = detailOpened else { return }
        detailOpened = nil
        activity.log(
            "todo.detail_viewed",
            .attention,
            target: .todo(detail.todo),
            ms: activity.milliseconds(since: opened),
            label: currentList?.item(detail.todo)?.todo.title,
            p: ["dwell_ms": .int(activity.milliseconds(since: opened)), "fields_activated": .int(fieldsActivated)]
        )
    }
}
