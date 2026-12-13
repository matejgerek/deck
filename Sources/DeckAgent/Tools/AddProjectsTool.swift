import DeckCore
import DeckState
import Foundation

@MainActor
enum AddProjectsTool: AgentTool {
    struct Input: Decodable {
        var projects: [NewProjectInput]
    }

    static let definition = ToolDefinition(
        name: "add_projects",
        title: "Add projects",
        description: "Create one or more Things projects in one call, optionally in an area and with headings. "
            + "Headings can only be set here, when the project is created. The answer gives the new project's id "
            + "and heading ids, so add_todos can fill it in the same command. Example: {\"projects\": [{\"title\": "
            + "\"Lisbon trip\", \"area\": \"Personal\", \"headings\": [\"Before\", \"There\"]}]}.",
        properties: [
            "projects": ToolDefinition.list(of: [
                "title": ToolDefinition.text("Project title"),
                "area": ToolDefinition.text("An area id such as area:W0RK3X, or its exact title"),
                "when": ToolDefinition.text("today, tomorrow, someday, a weekday name or YYYY-MM-DD; leave out for Anytime"),
                "deadline": ToolDefinition.text("YYYY-MM-DD or a weekday name"),
                "notes": ToolDefinition.text("Notes"),
                "headings": ToolDefinition.texts("Heading titles, in order"),
            ], required: ["title"], description: "The projects to add"),
        ],
        required: ["projects"],
        readOnly: false,
        idempotent: false
    )

    static func changeCount(of input: Input) -> Int {
        input.projects.count
    }

    static func run(_ input: Input, in context: ToolContext) async -> ToolResult {
        var problems = ProblemList()
        let index = input.projects.contains { $0.area != nil } ? await PlaceLoader(context: context).index(problems: &problems) : nil
        var drafts: [ProjectDraft] = []
        for (position, item) in input.projects.enumerated() {
            let name = "projects[\(position)] \(item.title.quoted())"
            if let draft = draft(item, name: name, index: index, problems: &problems, in: context) {
                drafts.append(draft)
            }
        }
        guard problems.isEmpty else { return .invalid(problems.lines, tool: definition.name) }
        var report = ChangeReport()
        for (position, draft) in drafts.enumerated() {
            guard context.isLive else {
                report.stop(remaining: drafts.count - position)
                break
            }
            context.begin("Adding project \(draft.title)")
            let (id, outcome) = await context.stores.writes.createProject(draft)
            report.add(outcome, suffix: await created(id, draft: draft, area: index?.areaTitle(draft.area), in: context))
        }
        return .changes(report)
    }

    private static func draft(
        _ item: NewProjectInput,
        name: String,
        index: PlaceIndex?,
        problems: inout ProblemList,
        in context: ToolContext
    ) -> ProjectDraft? {
        let before = problems.lines.count
        if item.title.trimmed.isEmpty { problems.add(name, "a project needs a title") }
        let when = item.when.flatMap { context.clock.when($0) }
        if item.when != nil, when == nil { problems.add(name, DayWords.whenProblem(item.when)) }
        let deadline = item.deadline.flatMap { context.clock.day($0) }
        if item.deadline != nil, deadline == nil { problems.add(name, DayWords.dayProblem(item.deadline)) }
        var area: AreaID?
        if let text = item.area, !PlaceIndex.isNone(text), let index {
            do throws(IDProblem) {
                area = try index.area(text, ids: context.ids).id
            } catch {
                problems.add(name, error.message)
            }
        }
        let headings = (item.headings ?? []).map(\.trimmed).filter { !$0.isEmpty }
        guard problems.lines.count == before else { return nil }
        return ProjectDraft(
            title: item.title.trimmed, notes: item.notes ?? "", area: area, when: when, deadline: deadline, headings: headings
        )
    }

    private static func created(_ id: ProjectID?, draft: ProjectDraft, area: String?, in context: ToolContext) async -> String {
        guard let id else { return "" }
        var suffix = " [\(context.ids.project(id))]"
        if let area { suffix += " in \(area)" }
        guard !draft.headings.isEmpty else { return suffix }
        let library = context.stores.library
        let project = try? await context.stores.read { try await library.places() }.project(id)
        let headings = project?.headings.map { "\($0.title) [\(context.ids.heading($0.id))]" } ?? draft.headings
        return suffix + ", headings: " + headings.joined(separator: ", ")
    }
}
