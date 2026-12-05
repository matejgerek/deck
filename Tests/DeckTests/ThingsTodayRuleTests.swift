import DeckCore
@testable import DeckThings
import Foundation
import Testing

struct ThingsTodayRuleTests {
    private let calendar = Calendar(identifier: .gregorian)
    private let today = Day(year: 2026, month: 12, day: 5)

    private var rule: ThingsTodayRule {
        let start = today.start(in: calendar) ?? Date()
        return ThingsTodayRule(day: today, dayStart: start, calendar: calendar)
    }

    private func row(
        _ id: String,
        status: ThingsTodoRow.Status = .open,
        start: Int = 1,
        startDay: Day? = nil,
        deadline: Day? = nil,
        evening: Bool = false,
        todayIndex: Int = 0,
        projectIsOpen: Bool = true,
        stopDate: Date? = nil
    ) -> ThingsTodoRow {
        ThingsTodoRow(
            uuid: id, title: id, notes: "", isProject: false, status: status, start: start,
            startDate: startDay.map(ThingsPackedDate.encode), isEvening: evening,
            deadline: deadline.map(ThingsPackedDate.encode), reminderTime: nil, todayIndex: todayIndex,
            todayReference: nil, position: 0, stopDate: stopDate, checklistTotal: 0, checklistOpen: 0,
            projectTitle: nil, projectPosition: nil, projectIsOpen: projectIsOpen, areaTitle: nil, areaPosition: nil
        )
    }

    @Test func includesScheduledItemsWhoseDateHasArrived() {
        let past = today.adding(days: -9, calendar: calendar)
        #expect(rule.includes(row("anytime", start: 1, startDay: today)))
        #expect(rule.includes(row("arrived", start: 2, startDay: past)))
    }

    @Test func excludesInboxFutureAndClosedProjects() {
        let future = today.adding(days: 1, calendar: calendar)
        #expect(!rule.includes(row("inbox", start: 0, startDay: today)))
        #expect(!rule.includes(row("upcoming", start: 2, startDay: future)))
        #expect(!rule.includes(row("closed project", startDay: today, projectIsOpen: false)))
    }

    @Test func includesDeadlinesDueTodayOrEarlier() {
        let yesterday = today.adding(days: -1, calendar: calendar)
        #expect(rule.includes(row("due", start: 0, deadline: today)))
        #expect(rule.includes(row("overdue", start: 0, deadline: yesterday)))
    }

    @Test func keepsOnlyItemsCompletedToday() {
        let start = today.start(in: calendar) ?? Date()
        #expect(rule.includes(row("done", status: .completed, startDay: today, stopDate: start.addingTimeInterval(60))))
        #expect(!rule.includes(row("old", status: .completed, startDay: today, stopDate: start.addingTimeInterval(-60))))
    }

    @Test func putsEveningAfterTodayAndDoneLast() {
        let start = today.start(in: calendar) ?? Date()
        let todos = rule.todos(from: [
            row("evening", startDay: today, evening: true),
            row("done", status: .completed, startDay: today, stopDate: start.addingTimeInterval(60)),
            row("second", startDay: today, todayIndex: 5),
            row("first", startDay: today, todayIndex: -5),
        ])
        #expect(todos.map(\.id.rawValue) == ["first", "second", "evening", "done"])
        #expect(todos[2].isEvening)
        #expect(todos[3].status == .completed)
    }
}
