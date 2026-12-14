import Foundation

struct ThingsTodayOrder: Sendable {
    var groupedByParent: Bool

    func sorted(_ rows: [ThingsTodoRow]) -> [ThingsTodoRow] {
        rows.sorted { lhs, rhs in
            let left = key(lhs), right = key(rhs)
            if left.group != right.group { return left.group < right.group }
            return left.order < right.order
        }
    }

    private func key(_ row: ThingsTodoRow) -> (group: (Int, Int, Int, Int), order: (Int, Int, Int, Int)) {
        let bucket = row.isEvening ? 1 : 0
        let reference = -(row.todayReference ?? row.startDate ?? row.deadline ?? 0)
        let order = (row.projectPosition ?? 0, reference, row.todayIndex, row.position)
        guard groupedByParent else { return ((bucket, 0, 0, 0), (0, reference, row.todayIndex, row.position)) }
        return switch (row.areaPosition, row.projectPosition) {
        case (nil, nil): ((bucket, 0, 0, 0), (0, reference, row.todayIndex, row.position))
        case (nil, .some): ((bucket, 1, 0, 1), order)
        case let (area?, nil): ((bucket, 2, area, 0), (0, reference, row.todayIndex, row.position))
        case let (area?, .some): ((bucket, 2, area, 1), order)
        }
    }
}
