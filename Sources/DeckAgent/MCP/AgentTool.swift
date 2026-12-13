import Foundation

@MainActor
protocol AgentTool {
    associatedtype Input: Decodable

    static var definition: ToolDefinition { get }

    static func run(_ input: Input, in context: ToolContext) async -> ToolResult
}

extension AgentTool {
    static func call(_ arguments: JSONValue, in context: ToolContext) async -> ToolResult {
        let input: Input
        do {
            input = try JSONDecoder().decode(Input.self, from: arguments.encoded())
        } catch {
            return .failure(ToolInputError.describe(error, tool: definition.name))
        }
        return await run(input, in: context)
    }
}
