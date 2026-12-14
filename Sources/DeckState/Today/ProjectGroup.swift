import DeckCore
import Foundation

public struct ProjectGroup: Identifiable, Hashable, Sendable {
    public var id: String
    public var title: String
    public var items: [TodayItem]
    public var inNow: Int

    static func make(
        _ items: [TodayItem],
        now: [TodayItem],
        day: Day,
        areaOf: (ProjectID) -> AreaID?
    ) -> [ProjectGroup] {
        var groups: [String: ProjectGroup] = [:]
        for item in items {
            let key = Self.key(item.todo)
            groups[key, default: ProjectGroup(id: key, title: Self.title(item.todo), items: [], inNow: 0)].items.append(item)
        }
        for item in now where !item.isDone {
            let key = Self.key(item.todo)
            groups[key, default: ProjectGroup(id: key, title: Self.title(item.todo), items: [], inNow: 0)].inNow += 1
        }
        let ranked = groups.values.map { group -> (group: ProjectGroup, rank: (urgency: Int, latest: Date)) in
            var group = group
            group.items.sort { Self.itemPrecedes($0, $1) }
            return (group, group.rank(on: day))
        }
        return ranked.sorted { lhs, rhs in
            if lhs.rank.urgency != rhs.rank.urgency { return lhs.rank.urgency < rhs.rank.urgency }
            if lhs.rank.latest != rhs.rank.latest { return lhs.rank.latest > rhs.rank.latest }
            return lhs.group.title.localizedStandardCompare(rhs.group.title) == .orderedAscending
        }.map(\.group)
    }

    private static func key(_ todo: Todo) -> String {
        if let project = todo.projectID { return "project:" + project.rawValue }
        if let area = todo.areaID { return "area:" + area.rawValue }
        return "none"
    }

    private static func title(_ todo: Todo) -> String {
        todo.project ?? todo.area ?? "No project or area"
    }

    private static func itemPrecedes(_ lhs: TodayItem, _ rhs: TodayItem) -> Bool {
        switch (lhs.todo.deadline, rhs.todo.deadline) {
        case let (left?, right?) where left != right: return left < right
        case (.some, nil): return true
        case (nil, .some): return false
        default: return (lhs.todo.created ?? .distantPast) > (rhs.todo.created ?? .distantPast)
        }
    }

    private func rank(on day: Day) -> (urgency: Int, latest: Date) {
        guard !items.isEmpty else { return (4, .distantPast) }
        let urgency = items.map { item -> Int in
            guard let deadline = item.todo.deadline else { return 3 }
            if deadline < day { return 0 }
            if deadline == day { return 1 }
            return 2
        }.min() ?? 3
        let latest = items.compactMap(\.todo.created).max() ?? .distantPast
        return (urgency, latest)
    }
}
