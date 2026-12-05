@testable import DeckThings
import Testing

struct ThingsTodayOrderTests {
    private func row(_ id: String, reference: Int, index: Int = 0, area: Int? = nil, project: Int? = nil) -> ThingsTodoRow {
        ThingsTodoRow(
            uuid: id, title: id, notes: "", isProject: false, status: .open, start: 1, startDate: reference,
            isEvening: false, deadline: nil, reminderTime: nil, todayIndex: index, todayReference: reference,
            position: 0, stopDate: nil, checklistTotal: 0, checklistOpen: 0, projectTitle: nil,
            projectPosition: project, projectIsOpen: true, areaTitle: nil, areaPosition: area
        )
    }

    @Test func newestArrivalsComeFirstThenManualOrder() {
        let order = ThingsTodayOrder(groupedByParent: false)
        let sorted = order.sorted([row("old", reference: 100), row("b", reference: 200, index: 3), row("a", reference: 200, index: -3)])
        #expect(sorted.map(\.uuid) == ["a", "b", "old"])
    }

    @Test func groupsByAreaThenProjectWhenThingsDoes() {
        let order = ThingsTodayOrder(groupedByParent: true)
        let sorted = order.sorted([
            row("area2", reference: 300, area: 2),
            row("area1 project", reference: 300, area: 1, project: 7),
            row("loose", reference: 100),
            row("area1", reference: 100, area: 1),
        ])
        #expect(sorted.map(\.uuid) == ["loose", "area1", "area1 project", "area2"])
    }
}
