import Foundation

@MainActor
protocol AgentTool {
    associatedtype Input: Decodable

    static var definition: ToolDefinition { get }

    static func run(_ input: Input, in context: ToolContext) async -> ToolResult

    static func changeCount(of input: Input) -> Int
}

extension AgentTool {
    static var changeLimit: Int { 50 }

    static func changeCount(of input: Input) -> Int { 0 }

    static func call(_ arguments: JSONValue, in context: ToolContext) async -> ToolResult {
        let input: Input
        do {
            input = try JSONDecoder().decode(Input.self, from: arguments.encoded())
        } catch {
            return .failure(ToolInputError.describe(error, tool: definition.name))
        }
        let count = changeCount(of: input)
        guard count <= changeLimit else {
            return .failure("Nothing was changed: \(definition.name) takes at most \(changeLimit) items in one call and got \(count). "
                + "Don't split it up; say the command asks for too many changes at once.")
        }
        return await run(input, in: context)
    }
}
