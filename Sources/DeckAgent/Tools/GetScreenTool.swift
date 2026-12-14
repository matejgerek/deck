import Foundation

@MainActor
enum GetScreenTool: AgentTool {
    struct Input: Decodable {}

    static let definition = ToolDefinition(
        name: "get_screen",
        title: "Read the screen",
        description: "What Deck shows right now, freshly built: the focused item, Open work (Now, then open to-dos by "
            + "project), the rest of today's "
            + "schedule with free time, meetings with suggested to-dos waiting, and the user's last moves, all with ids. "
            + "The prompt already ends with this text; call it only after changes, to see the new state.",
        properties: [:],
        required: [],
        readOnly: true,
        idempotent: true
    )

    static func run(_ input: Input, in context: ToolContext) async -> ToolResult {
        context.begin("Reading the screen")
        return .ok(ScreenText(stores: context.stores).build())
    }
}
