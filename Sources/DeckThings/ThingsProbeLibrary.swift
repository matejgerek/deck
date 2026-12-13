import DeckCore
import Foundation

struct ThingsProbeLibrary: Encodable {
    var areas = 0
    var projects = 0
    var projectsWithoutArea = 0
    var headings = 0
    var openTodosInProjects = 0
    var lists: [String: Int] = [:]
    var projectFilterMatchesCount: Bool?
    var idsRoundTrip: Bool?
    var ms = 0
    var errors: [String] = []

    static func collect(from provider: ThingsTodoProvider) async -> ThingsProbeLibrary {
        var report = ThingsProbeLibrary()
        let started = ContinuousClock.now
        do {
            let places = try await provider.places()
            report.areas = places.areas.count
            report.projects = places.projects.count
            report.projectsWithoutArea = places.projectsWithoutArea.count
            report.headings = places.projects.map(\.headings.count).reduce(0, +)
            report.openTodosInProjects = places.projects.map(\.openTodos).reduce(0, +)
            if let project = places.projects.first(where: { $0.openTodos > 0 }) {
                let todos = try await provider.todos(matching: TodoQuery(project: project.id))
                report.projectFilterMatchesCount = todos.count == project.openTodos
            }
        } catch {
            report.errors.append("places: \(error)")
        }
        for list in TodoList.allCases {
            do {
                let todos = try await provider.todos(matching: TodoQuery(list: list))
                report.lists[list.rawValue] = todos.count
                if list == .today, !todos.isEmpty {
                    let ids = todos.prefix(5).map(\.id)
                    report.idsRoundTrip = try await provider.todos(matching: TodoQuery(ids: ids)).map(\.id) == ids
                }
            } catch {
                report.errors.append("\(list.rawValue): \(error)")
            }
        }
        let elapsed = ContinuousClock.now - started
        report.ms = Int(elapsed.components.seconds * 1000 + elapsed.components.attoseconds / 1_000_000_000_000_000)
        return report
    }
}
