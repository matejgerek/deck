import DeckCore
import DeckState
import Foundation

@MainActor
enum GetTodosTool: AgentTool {
    struct Input: Decodable {
        var list: String?
        var project: String?
        var area: String?
        var tag: String?
        var search: String?
        var ids: [String]?
        var days: Int?

        var isToday: Bool {
            (list == nil || list == "today") && project == nil && area == nil && tag == nil && search == nil
        }
    }

    static let definition = ToolDefinition(
        name: "get_todos",
        title: "Read to-dos",
        description: "To-dos from any Things list, project, area or tag, or matching a search, one line each with ids. "
            + "With no arguments: Today, as Deck shows it. With ids: full details (notes, checklist, tags, deadline, "
            + "project, heading, reminder, linked meeting). Filters combine. "
            + "Example: {\"list\": \"upcoming\", \"days\": 14} or {\"project\": \"project:L4SS2Q\"}.",
        properties: [
            "list": ["enum": ["inbox", "today", "upcoming", "anytime", "someday", "logbook"]],
            "project": ToolDefinition.text("A project id such as project:L4SS2Q, or its exact title"),
            "area": ToolDefinition.text("An area id such as area:W0RK3X, or its exact title"),
            "tag": ToolDefinition.text("A tag name"),
            "search": ToolDefinition.text("Words in the title or notes"),
            "ids": ToolDefinition.texts("To-do ids for full details, such as [\"todo:R7KQ2A\"]"),
            "days": ["type": "integer", "description": "For upcoming: how many days ahead, default 7"],
        ],
        required: [],
        readOnly: true,
        idempotent: true
    )

    private static let limit = 60

    static func run(_ input: Input, in context: ToolContext) async -> ToolResult {
        if let ids = input.ids, !ids.isEmpty { return await details(ids, in: context) }
        if input.isToday { return today(in: context) }
        guard let query = await query(input, in: context) else {
            return .failure("Unknown list \(input.list?.quoted() ?? ""); use inbox, today, upcoming, anytime, someday or logbook.")
        }
        switch query {
        case let .failure(problem):
            return .failure(problem.message)
        case let .success((query, label)):
            context.begin("Reading \(label)")
            let library = context.stores.library
            do {
                let todos = try await context.stores.read { try await library.todos(matching: query) }
                return .ok(lines(todos, label: label, in: context))
            } catch {
                return .failure("Couldn't read \(label) from Things. \(error.sentence)")
            }
        }
    }

    private static func today(in context: ToolContext) -> ToolResult {
        context.begin("Reading Today")
        guard let list = context.stores.today.currentList else {
            return .ok("Today: \(ScreenText.reason(context.stores.today.list))")
        }
        let text = ItemText(ids: context.ids, clock: context.clock)
        let open = (list.today + list.evening).filter { !$0.isDone }
        var lines = ["Today, \(open.count) open:"] + open.map { text.todo($0.todo) }
        let done = list.done + (list.today + list.evening).filter(\.isDone)
        if !done.isEmpty { lines += ["Done today:"] + done.map { text.todo($0.todo) } }
        return .ok(lines: lines)
    }

    private static func lines(_ todos: [Todo], label: String, in context: ToolContext) -> String {
        let text = ItemText(ids: context.ids, clock: context.clock)
        guard !todos.isEmpty else { return "No to-dos in \(label)." }
        let header = "\(label.capitalizedFirst), \("to-do".plural(todos.count)):"
        var lines = [header] + todos.prefix(limit).map { text.todo($0, showWhen: true) }
        if todos.count > limit { lines.append("+\(todos.count - limit) more; narrow it with search, tag, project or area") }
        return lines.joined(separator: "\n")
    }

    private static func query(_ input: Input, in context: ToolContext) async -> Result<(TodoQuery, String), IDProblem>? {
        var query = TodoQuery(days: max(1, input.days ?? 7))
        var labels: [String] = []
        if let list = input.list {
            guard let parsed = TodoList(rawValue: list.lowercased()) else { return nil }
            query.list = parsed
            labels.append(parsed == .upcoming ? "Upcoming, next \(query.days) days" : parsed.rawValue.capitalizedFirst)
        }
        if input.project != nil || input.area != nil {
            let library = context.stores.library
            guard let places = try? await context.stores.read({ try await library.places() }) else {
                return .failure(IDProblem("Couldn't read projects and areas from Things; try again."))
            }
            let index = PlaceIndex(places: places)
            do {
                if let project = input.project {
                    let found = try index.project(project, ids: context.ids)
                    query.project = found.id
                    labels.append("project \(found.title)")
                }
                if let area = input.area {
                    let found = try index.area(area, ids: context.ids)
                    query.area = found.id
                    labels.append("area \(found.title)")
                }
            } catch {
                return .failure(error)
            }
        }
        if let tag = input.tag?.trimmed, !tag.isEmpty {
            query.tag = tag
            labels.append("tag \(tag)")
        }
        if let search = input.search?.trimmed, !search.isEmpty {
            query.search = search
            labels.append("matching \(search.quoted())")
        }
        return .success((query, labels.isEmpty ? "open to-dos" : labels.joined(separator: ", ")))
    }

    private static func details(_ texts: [String], in context: ToolContext) async -> ToolResult {
        var ids: [TodoID] = []
        var problems: [String] = []
        for text in texts {
            do {
                ids.append(try await context.resolve.todo(text))
            } catch {
                problems.append(error.message)
            }
        }
        context.begin(ids.count == 1 ? "Reading a to-do" : "Reading \(ids.count) to-dos")
        let library = context.stores.library
        let wanted = ids
        let found = (try? await context.stores.read { try await library.todos(matching: TodoQuery(ids: wanted)) }) ?? []
        let detail = TodoDetailText(ids: context.ids, clock: context.clock)
        var blocks: [String] = []
        for id in ids {
            if let todo = found.first(where: { $0.id == id }) ?? context.stores.todayItem(id)?.todo {
                blocks.append(detail.text(todo))
            } else {
                problems.append("Things has no to-do for \(context.ids.todo(id)) any more.")
            }
        }
        let text = (blocks + problems).joined(separator: "\n\n")
        return blocks.isEmpty ? .failure(text) : .ok(text, items: blocks.count)
    }
}
