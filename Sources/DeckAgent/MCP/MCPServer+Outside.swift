import DeckCore
import DeckState
import Foundation

extension MCPServer {
    public func handleOutside(connection: Int, body: Data) async -> Data? {
        await respond(to: body, as: .outside(connection: connection))
    }

    public func outsideClosed(_ connection: Int) {
        clients[connection] = nil
    }

    func callOutside(_ tool: ToolRunner, arguments: JSONValue, connection: Int) async -> JSONValue {
        let started = ContinuousClock.now
        let client = clients[connection] ?? OutsideClient.fallback
        let run = AgentRunID("o_" + String(UInt64.random(in: .min ... .max), radix: 36))
        let origin = ActivityOrigin.external(run: run, client: client)
        outsideTargets[run] = []
        let observer = AgentToolObserver(
            isLive: { _ in true },
            began: { [weak self] run, _, target in
                if let target { self?.outsideTargets[run]?.insert(target) }
            },
            ended: { _ in }
        )
        let context = ToolContext(stores: stores, run: run, observer: observer)
        let result = await ActivityOrigin.$current.withValue(origin) {
            await tool.call(arguments, context)
        }
        let touched = outsideTargets.removeValue(forKey: run)?.count ?? 0
        let actions = stores.board.actions
        let made = actions.changes(in: run).count
        let count = touched > 0 ? min(touched, made) : made
        actions.finishOutside(run, summary: OutsideSummary.text(client: client, tool: tool.definition.name, count: count))
        logCall(tool, result: result, since: started, origin: origin)
        return Self.content(result)
    }
}
