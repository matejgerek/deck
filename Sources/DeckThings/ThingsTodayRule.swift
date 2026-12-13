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
        return (open + done).map { $0.todo(today: day, calendar: calendar) }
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
}
