import DeckCore
import DeckState
import Foundation

@MainActor
public final class MCPServer {
    public var observer: AgentToolObserver = .silent

    let stores: AgentStores
    private let tools: [String: ToolRunner]
    private let toolList: JSONValue
    private var tails: [AgentRunID: RunTail] = [:]
    private var nextTail = 0

    init(stores: AgentStores) {
        self.stores = stores
        tools = Dictionary(ToolRunner.all.map { ($0.definition.name, $0) }, uniquingKeysWith: { first, _ in first })
        toolList = .array(ToolRunner.all.map(\.definition.json))
    }

    public func handle(run: AgentRunID, body: Data) async -> Data? {
        guard let message = JSONValue.decode(body) else {
            return RPC.error(id: .null, code: RPC.parseError, message: "Parse error").encoded()
        }
        guard message.isObject, let method = message["method"]?.string else {
            return RPC.error(id: message["id"] ?? .null, code: RPC.invalidRequest, message: "Invalid request").encoded()
        }
        guard let id = message["id"] else { return nil }
        let params = message["params"] ?? [:]
        switch method {
        case "initialize":
            return RPC.result(id: id, initializeResult(params)).encoded()
        case "ping":
            return RPC.result(id: id, [:]).encoded()
        case "tools/list":
            return RPC.result(id: id, ["tools": toolList]).encoded()
        case "tools/call":
            guard let name = params["name"]?.string, let tool = tools[name] else {
                let name = params["name"]?.string ?? ""
                return RPC.error(id: id, code: RPC.invalidParams, message: "Unknown tool \(name)").encoded()
            }
            let arguments = params["arguments"] ?? [:]
            let result = await serialized(run) { await self.call(tool, arguments: arguments, run: run) }
            return RPC.result(id: id, result).encoded()
        default:
            return RPC.error(id: id, code: RPC.methodNotFound, message: "Method not found: \(method)").encoded()
        }
    }

    private func initializeResult(_ params: JSONValue) -> JSONValue {
        [
            "protocolVersion": params["protocolVersion"] ?? .string(RPC.fallbackVersion),
            "capabilities": ["tools": ["listChanged": false]],
            "serverInfo": ["name": "deck", "title": "Deck", "version": "1"],
            "instructions": .string(AgentPrompt.instructions),
        ]
    }

    private func call(_ tool: ToolRunner, arguments: JSONValue, run: AgentRunID) async -> JSONValue {
        let started = ContinuousClock.now
        let result: ToolResult
        if observer.isLive(run) {
            let context = ToolContext(stores: stores, run: run, observer: observer)
            result = await ActivityOrigin.$current.withValue(.agent(run: run)) {
                await tool.call(arguments, context)
            }
            observer.ended(run)
        } else {
            result = ToolResult(text: "Stopped: the user cancelled this command. Don't call more tools.", isError: true,
                                items: 0, outcome: .cancelled)
        }
        let ms = Int((ContinuousClock.now - started) / .milliseconds(1))
        ActivityOrigin.$current.withValue(.agent(run: run)) {
            stores.activity.log("agent.tool_called", outcome: result.outcome, ms: ms, p: [
                "tool": .string(tool.definition.name), "items": .int(result.items),
            ])
        }
        return [
            "content": [["type": "text", "text": .string(result.text)]],
            "isError": .bool(result.isError),
        ]
    }

    private func serialized(_ run: AgentRunID, _ work: @escaping @MainActor () async -> JSONValue) async -> JSONValue {
        let previous = tails[run]?.task
        nextTail += 1
        let token = nextTail
        let task = Task { @MainActor in
            await previous?.value
            return await work()
        }
        tails[run] = RunTail(token: token, task: Task { _ = await task.value })
        let result = await task.value
        if tails[run]?.token == token { tails[run] = nil }
        return result
    }
}
