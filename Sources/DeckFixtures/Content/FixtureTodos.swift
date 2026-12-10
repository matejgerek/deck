import DeckCore
import Foundation

enum FixtureTodos {
    static func make(_ scenario: FixtureScenario, on day: FixtureDay) -> [Todo] {
        guard scenario != .empty else { return [] }
        let base = standard(on: day)
        return scenario == .busyDay ? base + busy(on: day) : base
    }

    private static func standard(on day: FixtureDay) -> [Todo] {
        [
            Todo(
                id: TodoID("t1"), title: "Review onboarding PR", notes: "github.com/…/pull/42",
                project: "Deck", tags: ["work", "30m"], deadline: day.day
            ),
            Todo(
                id: TodoID("t2"), title: "Prepare questions for Kovac call",
                notes: "Ask about the Q1 volume forecast before pricing.\n\nFrom Kovac Logistics weekly\ndeck://meeting/m1",
                area: "Kovac Logistics", tags: ["work", "20m"], deadline: day.day,
                checklist: ChecklistProgress(done: 1, total: 3),
                checklistItems: [
                    ChecklistItem(title: "Read last call's summary", isDone: true),
                    ChecklistItem(title: "Pull the November volumes"),
                    ChecklistItem(title: "Confirm the invoice contact"),
                ]
            ),
            Todo(
                id: TodoID("t3"), title: "Draft Q1 roadmap", notes: roadmapNotes, project: "Planning", tags: ["deep", "1h"],
                heading: "Bets", created: day.at(9, 0, daysFromToday: -8)
            ),
            Todo(
                id: TodoID("t4"), title: "Send November invoice", project: "Finance",
                tags: ["admin", "15m"], deadline: day.next("Fri")
            ),
            Todo(id: TodoID("t5"), title: "Reply to Martina about offsite", tags: ["email", "10m"]),
            Todo(id: TodoID("t6"), title: "Share Figma link with Tomáš", project: "Deck", tags: ["work", "5m"]),
            Todo(
                id: TodoID("t7"), title: "Book dentist appointment", isEvening: true, area: "Personal", tags: ["errand"],
                repeats: true
            ),
            Todo(
                id: TodoID("t8"), title: "Call mum", isEvening: true, area: "Personal",
                tags: ["family", "15m"], reminder: day.at(18, 0)
            ),
            Todo(id: TodoID("t0"), title: "Renew deck.dev domain", status: .completed, area: "Admin", tags: ["admin"]),
            Todo(id: TodoID("t9"), title: "Update Xcode", status: .completed, project: "Deck", tags: ["admin"]),
            Todo(id: TodoID("t10"), title: "Expense receipts", status: .completed, area: "Admin", tags: ["admin"]),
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
                id: TodoID("t9"), title: "Check analytics export fields for Petra", project: "Deck",
                tags: ["work", "30m"], deadline: day.next("Thu")
            ),
            Todo(id: TodoID("t10"), title: "Prepare Q1 capacity plan", area: "Kovac Logistics", tags: ["deep", "1h"]),
            Todo(
                id: TodoID("t11"), title: "Update onboarding copy", project: "Deck", tags: ["writing"],
                deadline: day.day.adding(days: -1, calendar: day.calendar), checklist: ChecklistProgress(done: 2, total: 5)
            ),
            Todo(id: TodoID("t12"), title: "Book a room for final rounds", area: "Hiring", tags: ["admin", "5m"]),
            Todo(id: TodoID("t13"), title: "Water the plants", isEvening: true, area: "Personal", tags: ["home"]),
            Todo(id: TodoID("t14"), title: "Send staging credentials", status: .completed, project: "Deck", tags: ["work"]),
        ]
    }
}
