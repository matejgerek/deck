import DeckCore
import Foundation

@MainActor
enum GetProjectsTool: AgentTool {
    struct Input: Decodable {
        var area: String?
        var includeHeadings: Bool?

        private enum CodingKeys: String, CodingKey {
            case area
            case includeHeadings = "include_headings"
        }
    }

    static let definition = ToolDefinition(
        name: "get_projects",
        title: "Read projects and areas",
        description: "Areas with their open projects, each with its id, open to-do count, deadline and headings. "
            + "Use it to find a project, area or heading id before adding or moving to-dos. "
            + "Example: {\"area\": \"Work\"}.",
        properties: [
            "area": ToolDefinition.text("Only this area: an area id such as area:W0RK3X, or its exact title"),
            "include_headings": ["type": "boolean", "description": "List each project's headings with ids (default true)"],
        ],
        required: [],
        readOnly: true,
        idempotent: true
    )

    static func run(_ input: Input, in context: ToolContext) async -> ToolResult {
        context.begin("Reading projects")
        let library = context.stores.library
        let places: Places
        do throws(AgentError) {
            places = try await context.stores.read { try await library.places() }
        } catch {
            return .failure("Couldn't read projects from Things. \(error.sentence)")
        }
        let index = PlaceIndex(places: places)
        var areas = places.areas
        if let wanted = input.area {
            do throws(IDProblem) {
                areas = [try index.area(wanted, ids: context.ids)]
            } catch {
                return .failure(error.message)
            }
        }
        let headings = input.includeHeadings ?? true
        var lines: [String] = []
        for area in areas {
            lines.append("\(area.title) [\(context.ids.area(area.id))]")
            lines += area.projects.isEmpty ? ["  no open projects"] : area.projects.map { line($0, headings: headings, in: context) }
        }
        if input.area == nil, !places.projectsWithoutArea.isEmpty {
            lines.append("No area")
            lines += places.projectsWithoutArea.map { line($0, headings: headings, in: context) }
        }
        return .ok(lines.isEmpty ? "Things has no areas or open projects." : lines.joined(separator: "\n"), items: lines.count)
    }

    private static func line(_ project: Project, headings: Bool, in context: ToolContext) -> String {
        var parts = ["  [\(context.ids.project(project.id))] \(project.title)", "\(project.openTodos) open"]
        if let when = project.when { parts.append(ItemText(ids: context.ids, clock: context.clock).whenText(when)) }
        if let deadline = project.deadline { parts.append("deadline \(context.clock.relative(deadline))") }
        if headings, !project.headings.isEmpty {
            let list = project.headings.map { "\($0.title) [\(context.ids.heading($0.id))]" }
            parts.append("headings: " + list.joined(separator: ", "))
        }
        return parts.joined(separator: " · ")
    }
}
