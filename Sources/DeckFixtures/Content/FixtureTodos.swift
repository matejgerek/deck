import DeckCore
import Foundation

enum FixtureTodos {
    static func make(_ scenario: FixtureScenario, on day: FixtureDay) -> [Todo] {
        guard scenario != .empty else { return [] }
        return [
            Todo(
                id: TodoID("t1"), title: "Review onboarding PR", notes: "github.com/…/pull/42",
                project: "Deck", tags: ["work", "30m"], deadline: day.day
            ),
            Todo(
                id: TodoID("t2"), title: "Prepare questions for Kovac call", area: "Kovac Logistics",
                tags: ["work", "20m"], deadline: day.day, checklist: ChecklistProgress(done: 1, total: 3)
            ),
            Todo(id: TodoID("t3"), title: "Draft Q1 roadmap", project: "Planning", tags: ["deep", "1h"]),
            Todo(
                id: TodoID("t4"), title: "Send November invoice", project: "Finance",
                tags: ["admin", "15m"], deadline: day.next("Fri")
            ),
            Todo(id: TodoID("t5"), title: "Reply to Martina about offsite", tags: ["email", "10m"]),
            Todo(id: TodoID("t6"), title: "Share Figma link with Tomáš", project: "Deck", tags: ["work", "5m"]),
            Todo(id: TodoID("t7"), title: "Book dentist appointment", isEvening: true, area: "Personal", tags: ["errand"]),
            Todo(
                id: TodoID("t8"), title: "Call mum", isEvening: true, area: "Personal",
                tags: ["family", "15m"], reminder: day.at(18, 0)
            ),
            Todo(id: TodoID("t0"), title: "Renew deck.dev domain", status: .completed, area: "Admin", tags: ["admin"]),
        ]
    }
}
