import DeckCore
import Foundation

enum FixtureTodos {
    static func make(_ scenario: FixtureScenario, on day: FixtureDay) -> FixtureTodoContent {
        guard scenario != .empty else { return FixtureTodoContent() }
        let today = scenario == .busyDay ? standard(on: day) + busy(on: day) : standard(on: day)
        return FixtureTodoContent(
            todos: today + FixtureLibraryTodos.make(on: day),
            areas: FixturePlaces.areas,
            projects: FixturePlaces.projects(on: day),
            inbox: FixtureLibraryTodos.inbox,
            logged: FixtureLibraryTodos.logged
        )
    }

    private static func standard(on day: FixtureDay) -> [Todo] {
        [
            Todo(
                id: TodoID("t1"), title: "Review onboarding PR", notes: "github.com/…/pull/42",
                project: "Deck", projectID: FixturePlaces.deck, tags: ["work", "30m"], deadline: day.day, when: .today
            ),
            Todo(
                id: TodoID("t2"), title: "Prepare questions for Kovac call",
                notes: "Ask about the Q1 volume forecast before pricing.\n\nFrom Kovac Logistics weekly\ndeck://meeting/m1",
                area: "Kovac Logistics", areaID: FixturePlaces.kovac, tags: ["work", "20m"], deadline: day.day,
                checklist: ChecklistProgress(done: 1, total: 3),
                checklistItems: [
                    ChecklistItem(title: "Read last call's summary", isDone: true),
                    ChecklistItem(title: "Pull the November volumes"),
                    ChecklistItem(title: "Confirm the invoice contact"),
                ],
                when: .today
            ),
            Todo(
                id: TodoID("t3"), title: "Draft Q1 roadmap", notes: roadmapNotes, project: "Planning",
                projectID: FixturePlaces.planning, tags: ["deep", "1h"], heading: "Bets", headingID: FixturePlaces.bets,
                when: .today, created: day.at(9, 0, daysFromToday: -8)
            ),
            Todo(
                id: TodoID("t4"), title: "Send November invoice", project: "Finance", projectID: FixturePlaces.finance,
                tags: ["admin", "15m"], deadline: day.next("Fri"), when: nil, created: day.at(9, 0, daysFromToday: -5)
            ),
            Todo(
                id: TodoID("t5"), title: "Reply to Martina about offsite", tags: ["email", "10m"], when: nil,
                created: day.at(10, 0, daysFromToday: -30), modified: day.at(10, 0, daysFromToday: -21)
            ),
            Todo(
                id: TodoID("t6"), title: "Share Figma link with Tomáš", project: "Deck", projectID: FixturePlaces.deck,
                tags: ["work", "5m"], when: nil, created: day.at(8, 30)
            ),
            Todo(
                id: TodoID("t7"), title: "Book dentist appointment", isEvening: true, area: "Personal",
                areaID: FixturePlaces.personal, tags: ["errand"], when: .evening, repeats: true
            ),
            Todo(
                id: TodoID("t8"), title: "Call mum", isEvening: true, area: "Personal", areaID: FixturePlaces.personal,
                tags: ["family", "15m"], reminder: day.at(18, 0), when: .evening
            ),
            Todo(
                id: TodoID("t0"), title: "Renew deck.dev domain", status: .completed, area: "Admin",
                areaID: FixturePlaces.admin, tags: ["admin"], when: .today
            ),
            Todo(
                id: TodoID("t9"), title: "Update Xcode", status: .completed, project: "Deck", projectID: FixturePlaces.deck,
                tags: ["admin"], when: .today
            ),
            Todo(
                id: TodoID("t10"), title: "Expense receipts", status: .completed, area: "Admin", areaID: FixturePlaces.admin,
                tags: ["admin"], when: .today
            ),
        ]
    }

    private static let roadmapNotes = """
        Three bets for the quarter, one page.

        1. Meetings: transcripts land in Today without manual work.
        2. Calendar: blocking time from a to-do in two keys.
        3. Capture: one hotkey from anywhere.
        4. Polish: the board opens under 100 ms.
        5. Reliability: every write confirms or says why not.
        6. Settings: nothing personal hard-coded.
        7. Release: weekly builds through Hub.

        Open question: is the meetings bet too big for one quarter?
        Compare with last quarter's plan before sharing.
        """

    private static func busy(on day: FixtureDay) -> [Todo] {
        [
            Todo(
                id: TodoID("t15"), title: "Check analytics export fields for Petra", project: "Deck",
                projectID: FixturePlaces.deck, tags: ["work", "30m"], deadline: day.next("Thu"), when: nil,
                created: day.at(9, 0, daysFromToday: -4)
            ),
            Todo(
                id: TodoID("t16"), title: "Prepare Q1 capacity plan", area: "Kovac Logistics", areaID: FixturePlaces.kovac,
                tags: ["deep", "1h"], when: nil, created: day.at(9, 0, daysFromToday: -1)
            ),
            Todo(
                id: TodoID("t11"), title: "Update onboarding copy", project: "Deck", projectID: FixturePlaces.deck,
                tags: ["writing"], deadline: day.day.adding(days: -1, calendar: day.calendar),
                checklist: ChecklistProgress(done: 2, total: 5), when: nil, created: day.at(9, 0, daysFromToday: -9)
            ),
            Todo(
                id: TodoID("t12"), title: "Book a room for final rounds", area: "Hiring", areaID: FixturePlaces.hiring,
                tags: ["admin", "5m"], when: nil, created: day.at(9, 0, daysFromToday: -6)
            ),
            Todo(
                id: TodoID("t13"), title: "Water the plants", isEvening: true, area: "Personal", areaID: FixturePlaces.personal,
                tags: ["home"], when: .evening
            ),
            Todo(
                id: TodoID("t14"), title: "Send staging credentials", status: .completed, project: "Deck",
                projectID: FixturePlaces.deck, tags: ["work"], when: .today
            ),
        ]
    }
}
