import Foundation

@MainActor
struct ToolRunner {
    let definition: ToolDefinition
    let call: @MainActor (JSONValue, ToolContext) async -> ToolResult

    init<Tool: AgentTool>(_ tool: Tool.Type) {
        definition = tool.definition
        call = { arguments, context in await tool.call(arguments, in: context) }
    }

    static let all: [ToolRunner] = [
        ToolRunner(GetScreenTool.self),
        ToolRunner(GetActivityTool.self),
        ToolRunner(GetTodosTool.self),
        ToolRunner(GetProjectsTool.self),
        ToolRunner(GetMeetingTool.self),
        ToolRunner(FindMeetingsTool.self),
        ToolRunner(GetScheduleTool.self),
        ToolRunner(AddTodosTool.self),
        ToolRunner(UpdateTodosTool.self),
        ToolRunner(AddProjectsTool.self),
        ToolRunner(UpdateProjectsTool.self),
        ToolRunner(ReviewSuggestionsTool.self),
        ToolRunner(BlockTimeTool.self),
    ]
}
