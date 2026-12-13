import DeckCore
import Foundation

enum FixturePlaces {
    static let work = AreaID("a-work")
    static let kovac = AreaID("a-kovac")
    static let hiring = AreaID("a-hiring")
    static let admin = AreaID("a-admin")
    static let personal = AreaID("a-personal")

    static let deck = ProjectID("p-deck")
    static let planning = ProjectID("p-planning")
    static let rollout = ProjectID("p-kovac-rollout")
    static let designer = ProjectID("p-designer")
    static let finance = ProjectID("p-finance")
    static let lisbon = ProjectID("p-lisbon")
    static let reading = ProjectID("p-reading")

    static let build = HeadingID("h-deck-build")
    static let release = HeadingID("h-deck-release")
    static let bets = HeadingID("h-planning-bets")
    static let later = HeadingID("h-planning-later")
    static let sourcing = HeadingID("h-designer-sourcing")
    static let interviews = HeadingID("h-designer-interviews")
    static let before = HeadingID("h-lisbon-before")
    static let there = HeadingID("h-lisbon-there")

    static let areas = [
        Area(id: work, title: "Work"),
        Area(id: kovac, title: "Kovac Logistics"),
        Area(id: hiring, title: "Hiring"),
        Area(id: admin, title: "Admin"),
        Area(id: personal, title: "Personal"),
    ]

    static func projects(on day: FixtureDay) -> [Project] {
        [
            Project(
                id: deck, title: "Deck", notes: "The overlay for Today, meetings and calendar.", areaID: work,
                headings: [Heading(id: build, title: "Build"), Heading(id: release, title: "Release")]
            ),
            Project(
                id: planning, title: "Planning", notes: "Quarter plan, one page.", areaID: work,
                deadline: day.day.adding(days: 18, calendar: day.calendar),
                headings: [Heading(id: bets, title: "Bets"), Heading(id: later, title: "Later")]
            ),
            Project(
                id: rollout, title: "Kovac rollout", notes: "Move their dispatch team to the new portal.", areaID: kovac,
                deadline: day.day.adding(days: 14, calendar: day.calendar)
            ),
            Project(
                id: designer, title: "Hire a product designer", areaID: hiring,
                headings: [Heading(id: sourcing, title: "Sourcing"), Heading(id: interviews, title: "Interviews")]
            ),
            Project(id: finance, title: "Finance", areaID: admin),
            Project(
                id: lisbon, title: "Lisbon trip", areaID: personal, when: .someday,
                headings: [Heading(id: before, title: "Before"), Heading(id: there, title: "There")]
            ),
            Project(id: reading, title: "Read Shape Up", notes: "One chapter a week."),
        ]
    }
}
