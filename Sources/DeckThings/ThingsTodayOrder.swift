import Foundation

struct ThingsTodayOrder: Sendable {
    var groupedByParent: Bool

    func sorted(_ rows: [ThingsTodoRow]) -> [ThingsTodoRow] {
        rows.sorted { lhs, rhs in
            let left = key(lhs), right = key(rhs)
            if left.group != right.group { return left.group.lexicographicallyPrecedes(right.group) }
            return (left.reference, left.index, left.position) < (right.reference, right.index, right.position)
        }
    }

    private func key(_ row: ThingsTodoRow) -> (group: [Int], reference: Int, index: Int, position: Int) {
        let bucket = row.isEvening ? 1 : 0
        let reference = -(row.todayReference ?? row.startDate ?? row.deadline ?? 0)
        guard groupedByParent else { return ([bucket], reference, row.todayIndex, row.position) }
        let group: [Int] = switch (row.areaPosition, row.projectPosition) {
        case (nil, nil): [bucket, 0, 0, 0, 0]
        case let (nil, project?): [bucket, 1, 0, 1, project]
        case let (area?, nil): [bucket, 2, area, 0, 0]
        case let (area?, project?): [bucket, 2, area, 1, project]
        }
        return (group, reference, row.todayIndex, row.position)
    }
}
