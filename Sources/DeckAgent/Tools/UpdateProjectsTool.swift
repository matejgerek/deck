import DeckCore
import DeckState
import Foundation

@MainActor
enum UpdateProjectsTool: AgentTool {
    struct Input: Decodable {
        var changes: [ProjectChangeInput]
    }

    static let definition = ToolDefinition(
        name: "update_projects",
        title: "Update projects",
        description: "Change one or more Things projects in one call: complete, cancel or reopen, move to another day, "
            + "rename, edit notes or deadline, or move to another area (none takes it out of its area). Completing a "
            + "project that still has open to-dos fails and lists them. Example: {\"changes\": [{\"id\": "
            + "\"project:L4SS2Q\", \"when\": \"someday\"}, {\"id\": \"project:P9RT3D\", \"area\": \"area:W0RK3X\"}]}.",
        properties: [
            "changes": ToolDefinition.list(of: [
                "id": ToolDefinition.text("A project id such as project:L4SS2Q"),
                "status": ["enum": ["done", "open", "canceled"]],
                "when": ToolDefinition.text("today, tomorrow, someday, a weekday name, or YYYY-MM-DD"),
                "title": ToolDefinition.text("New title"),
                "notes": ToolDefinition.text("Replaces the notes"),
                "deadline": ["type": ["string", "null"], "description": "YYYY-MM-DD, or null to clear"],
                "area": ToolDefinition.text("Move to this area: an area id such as area:W0RK3X, its title, or none"),
            ], required: ["id"], description: "One entry per project"),
        ],
        required: ["changes"],
        readOnly: false,
        idempotent: true
    )

    static func changeCount(of input: Input) -> Int {
        input.changes.count
    }

    static func run(_ input: Input, in context: ToolContext) async -> ToolResult {
        var problems = ProblemList()
        guard let index = await PlaceLoader(context: context).index(problems: &problems) else {
            return .failure(problems.lines.joined(separator: "\n"))
        }
        var plans: [(Project, [ProjectMutation], String?)] = []
        for (position, change) in input.changes.enumerated() {
            let name = "changes[\(position)] \(change.id)"
            do throws(IDProblem) {
                let project = try index.project(change.id, ids: context.ids)
                let (mutations, areaTitle) = try mutations(change, index: index, in: context)
                plans.append((project, mutations, areaTitle))
            } catch {
                problems.add(name, error.message)
            }
        }
        guard problems.isEmpty else { return .invalid(problems.lines, tool: definition.name) }
        var report = ChangeReport()
        for (position, (project, mutations, areaTitle)) in plans.enumerated() {
            guard context.isLive else {
                report.stop(remaining: plans.count - position)
                break
            }
            context.begin(plans.count == 1 ? "Changing project \(project.title)" : "Changing \(plans.count) projects", .project(project.id))
            for mutation in mutations {
                report.add(await context.stores.writes.apply(mutation, to: project, areaTitle: areaTitle))
            }
        }
        return .changes(report)
    }

    private static func edit(_ change: ProjectChangeInput, clock: AgentClock) throws(IDProblem) -> ProjectEdit? {
        var edit = ProjectEdit(notes: change.notes)
        if let title = change.title {
            guard !title.trimmed.isEmpty else { throw IDProblem("a project needs a title") }
            edit.title = title.trimmed
        }
        if let deadline = change.deadline {
            guard let parsed = deadline.change(with: clock) else {
                if case let .text(text) = deadline { throw IDProblem(DayWords.dayProblem(text)) }
                throw IDProblem("the deadline isn't a date")
            }
            edit.deadline = parsed
        }
        return edit.title != nil || edit.notes != nil || edit.deadline != nil ? edit : nil
    }

    private static func mutations(
        _ change: ProjectChangeInput,
        index: PlaceIndex,
        in context: ToolContext
    ) throws(IDProblem) -> ([ProjectMutation], String?) {
        let clock = context.clock
        var mutations: [ProjectMutation] = []
        if let edit = try edit(change, clock: clock) { mutations.append(.edit(edit)) }
        var areaTitle: String?
        if let area = change.area {
            let found = PlaceIndex.isNone(area) ? nil : try index.area(area, ids: context.ids)
            areaTitle = found?.title
            mutations.append(.move(toArea: found?.id))
        }
        if let when = change.when {
            guard let parsed = clock.when(when), parsed != .evening else {
                throw IDProblem(DayWords.whenProblem(when))
            }
            mutations.append(.schedule(parsed))
        }
        if let status = change.status {
            guard let parsed = TodoUpdateBuilder.status(status) else {
                throw IDProblem("status \(status.quoted()) isn't done, open or canceled")
            }
            mutations.append(parsed == .completed ? .complete : parsed == .canceled ? .cancel : .reopen)
        }
        guard !mutations.isEmpty else { throw IDProblem("nothing to change; give status, when, title, notes, deadline or area") }
        return (mutations, areaTitle)
    }
}
