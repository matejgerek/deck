import DeckCore
import Foundation

extension ThingsTodoRow {
    func todo(today: Day, calendar: Calendar) -> Todo {
        let todoStatus: TodoStatus = switch status {
        case .open: .open
        case .completed: .completed
        case .canceled: .canceled
        }
        return Todo(
            id: TodoID(uuid),
            title: title,
            notes: notes,
            kind: isProject ? .project : .todo,
            status: todoStatus,
            isEvening: isEvening,
            project: projectTitle,
            projectID: projectID.map { ProjectID($0) },
            area: areaTitle,
            areaID: areaID.map { AreaID($0) },
            tags: tags,
            deadline: isTemplate ? nil : deadline.flatMap(ThingsPackedDate.decode),
            reminder: reminder(calendar: calendar),
            checklist: checklistTotal > 0
                ? ChecklistProgress(done: checklistTotal - checklistOpen, total: checklistTotal)
                : nil,
            checklistItems: checklistItems,
            heading: headingTitle,
            headingID: headingID.map { HeadingID($0) },
            when: schedule(today: today),
            scheduledDay: isTemplate ? nil : startDate.flatMap(ThingsPackedDate.decode),
            repeats: repeats,
            created: created,
            modified: modified
        )
    }

    func upcomingDate(after today: Int) -> Int {
        if isTemplate { return nextInstanceStart ?? Int.max }
        return [startDate, deadline].compactMap(\.self).filter { $0 > today }.min() ?? Int.max
    }

    private func schedule(today: Day) -> TodoSchedule? {
        if isTemplate { return nextInstanceStart.flatMap(ThingsPackedDate.decode).map(TodoSchedule.date) }
        return ThingsSchedule.decode(
            start: start,
            startDate: startDate,
            isEvening: isEvening,
            today: ThingsPackedDate.encode(today)
        )
    }

    private func reminder(calendar: Calendar) -> Date? {
        guard let packed = reminderTime, let time = ThingsReminderTime.decode(packed),
              let startDay = (isTemplate ? nextInstanceStart : startDate).flatMap(ThingsPackedDate.decode) else { return nil }
        return time.on(startDay, calendar: calendar)
    }
}
