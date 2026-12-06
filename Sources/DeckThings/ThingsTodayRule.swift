import DeckCore
import Foundation

struct ThingsTodayRule: Sendable {
    var day: Day
    var dayStart: Date
    var calendar: Calendar
    var order = ThingsTodayOrder(groupedByParent: false)

    private var today: Int { ThingsPackedDate.encode(day) }

    func includes(_ row: ThingsTodoRow) -> Bool {
        guard row.projectIsOpen, isDue(row) else { return false }
        switch row.status {
        case .open: return true
        case .completed, .canceled: return row.stopDate.map { $0 >= dayStart } ?? false
        }
    }

    func todos(from rows: [ThingsTodoRow]) -> [Todo] {
        let included = rows.filter(includes)
        let open = order.sorted(included.filter { $0.status == .open })
        let done = included
            .filter { $0.status != .open }
            .sorted { ($0.stopDate ?? dayStart) < ($1.stopDate ?? dayStart) }
        return (open + done).map(todo)
    }

    private func isDue(_ row: ThingsTodoRow) -> Bool {
        if let start = row.startDate, start <= today, row.start == 1 || row.start == 2 {
            return true
        }
        if let deadline = row.deadline, deadline <= today {
            return true
        }
        return false
    }

    private func todo(_ row: ThingsTodoRow) -> Todo {
        let status: TodoStatus = switch row.status {
        case .open: .open
        case .completed: .completed
        case .canceled: .canceled
        }
        return Todo(
            id: TodoID(row.uuid),
            title: row.title,
            notes: row.notes,
            kind: row.isProject ? .project : .todo,
            status: status,
            isEvening: row.isEvening,
            project: row.projectTitle,
            area: row.areaTitle,
            tags: row.tags,
            deadline: row.deadline.flatMap(ThingsPackedDate.decode),
            reminder: reminder(row),
            checklist: row.checklistTotal > 0
                ? ChecklistProgress(done: row.checklistTotal - row.checklistOpen, total: row.checklistTotal)
                : nil,
            checklistItems: row.checklistItems,
            heading: row.headingTitle,
            repeats: row.repeats,
            created: row.created,
            modified: row.modified
        )
    }

    private func reminder(_ row: ThingsTodoRow) -> Date? {
        guard let packed = row.reminderTime, let time = ThingsReminderTime.decode(packed),
              let startDay = row.startDate.flatMap(ThingsPackedDate.decode) else { return nil }
        return time.on(startDay, calendar: calendar)
    }
}
