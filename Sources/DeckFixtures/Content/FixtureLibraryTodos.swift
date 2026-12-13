import DeckCore
import Foundation

enum FixtureLibraryTodos {
    static let inbox: Set<TodoID> = [TodoID("i1"), TodoID("i2"), TodoID("i3")]
    static let logged: Set<TodoID> = [TodoID("l1"), TodoID("l2"), TodoID("l3"), TodoID("l4")]

    static func make(on day: FixtureDay) -> [Todo] {
        inboxTodos() + upcoming(on: day) + anytime() + someday() + logbook(on: day)
    }

    private static func inboxTodos() -> [Todo] {
        [
            Todo(id: TodoID("i1"), title: "Look into the Linear webhook"),
            Todo(id: TodoID("i2"), title: "Gift idea for Ema's birthday", notes: "She mentioned the ceramics class."),
            Todo(id: TodoID("i3"), title: "Read the Swift 6.2 concurrency notes", tags: ["reading"]),
        ]
    }

    private static func upcoming(on day: FixtureDay) -> [Todo] {
        let date = { (offset: Int) in day.day.adding(days: offset, calendar: day.calendar) ?? day.day }
        return [
            Todo(
                id: TodoID("u1"), title: "Prepare Kovac quarterly review", project: "Kovac rollout",
                projectID: FixturePlaces.rollout, tags: ["work", "1h"], deadline: date(5), when: .date(date(3))
            ),
            Todo(
                id: TodoID("u2"), title: "Pay rent", area: "Personal", areaID: FixturePlaces.personal,
                when: .date(date(4)), repeats: true
            ),
            Todo(
                id: TodoID("u3"), title: "Publish Deck release notes", project: "Deck", projectID: FixturePlaces.deck,
                tags: ["writing"], deadline: date(2), heading: "Release", headingID: FixturePlaces.release
            ),
            Todo(
                id: TodoID("u4"), title: "Renew passport", area: "Personal", areaID: FixturePlaces.personal,
                tags: ["errand"], when: .date(date(9))
            ),
        ]
    }

    private static func anytime() -> [Todo] {
        [
            Todo(
                id: TodoID("a1"), title: "Write the capture hotkey spec", project: "Deck", projectID: FixturePlaces.deck,
                tags: ["writing"], heading: "Build", headingID: FixturePlaces.build
            ),
            Todo(
                id: TodoID("a2"), title: "Benchmark board open time", project: "Deck", projectID: FixturePlaces.deck,
                tags: ["deep"], heading: "Build", headingID: FixturePlaces.build
            ),
            Todo(
                id: TodoID("a3"), title: "Shortlist portfolio reviews", project: "Hire a product designer",
                projectID: FixturePlaces.designer, heading: "Sourcing", headingID: FixturePlaces.sourcing
            ),
            Todo(
                id: TodoID("a4"), title: "Draft the interview loop", project: "Hire a product designer",
                projectID: FixturePlaces.designer,
                checklist: ChecklistProgress(done: 0, total: 2),
                checklistItems: [ChecklistItem(title: "Portfolio review"), ChecklistItem(title: "Design exercise")],
                heading: "Interviews", headingID: FixturePlaces.interviews
            ),
            Todo(id: TodoID("a5"), title: "Collect Q4 receipts", project: "Finance", projectID: FixturePlaces.finance, tags: ["admin"]),
            Todo(id: TodoID("a6"), title: "Outline a hiring scorecard", area: "Hiring", areaID: FixturePlaces.hiring),
            Todo(id: TodoID("a7"), title: "Chapter 3: Set boundaries", project: "Read Shape Up", projectID: FixturePlaces.reading),
            Todo(
                id: TodoID("a8"), title: "List open questions on Q1 bets", project: "Planning", projectID: FixturePlaces.planning,
                heading: "Later", headingID: FixturePlaces.later
            ),
        ]
    }

    private static func someday() -> [Todo] {
        [
            Todo(id: TodoID("s1"), title: "Try a standing desk", area: "Personal", areaID: FixturePlaces.personal, when: .someday),
            Todo(
                id: TodoID("s2"), title: "Explore a Linux build of Deck", project: "Deck", projectID: FixturePlaces.deck,
                when: .someday
            ),
            Todo(
                id: TodoID("s3"), title: "Book Lisbon flights", project: "Lisbon trip", projectID: FixturePlaces.lisbon,
                heading: "Before", headingID: FixturePlaces.before, when: .someday
            ),
        ]
    }

    private static func logbook(on day: FixtureDay) -> [Todo] {
        [
            Todo(
                id: TodoID("l1"), title: "Ship Deck 0.4.2", status: .completed, project: "Deck", projectID: FixturePlaces.deck,
                heading: "Release", headingID: FixturePlaces.release, modified: day.at(17, 40, daysFromToday: -1)
            ),
            Todo(
                id: TodoID("l2"), title: "Pick up dry cleaning", status: .canceled, area: "Personal",
                areaID: FixturePlaces.personal, modified: day.at(12, 5, daysFromToday: -2)
            ),
            Todo(
                id: TodoID("l3"), title: "Intro call with Kovac", status: .completed, area: "Kovac Logistics",
                areaID: FixturePlaces.kovac, modified: day.at(15, 0, daysFromToday: -3)
            ),
            Todo(
                id: TodoID("l4"), title: "Send October invoice", status: .completed, project: "Finance",
                projectID: FixturePlaces.finance, modified: day.at(10, 30, daysFromToday: -30)
            ),
        ]
    }
}
