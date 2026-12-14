import DeckCore
import Foundation

public struct ActivityOrigin: Hashable, Sendable {
    @TaskLocal public static var current: ActivityOrigin?

    public var actor: ActivityActor
    public var source: ActivitySource
    public var command: CommandID?
    public var run: AgentRunID?
    public var client: String?

    public init(
        actor: ActivityActor,
        source: ActivitySource,
        command: CommandID? = nil,
        run: AgentRunID? = nil,
        client: String? = nil
    ) {
        self.actor = actor
        self.source = source
        self.command = command
        self.run = run
        self.client = client
    }

    public static let system = ActivityOrigin(actor: .system, source: .auto)

    public static func user(_ source: ActivitySource, command: CommandID? = nil) -> ActivityOrigin {
        ActivityOrigin(actor: .user, source: source, command: command)
    }

    public static func agent(run: AgentRunID, source: ActivitySource = .mcp) -> ActivityOrigin {
        ActivityOrigin(actor: .agent, source: source, run: run)
    }

    public static func external(run: AgentRunID, client: String) -> ActivityOrigin {
        ActivityOrigin(actor: .agent, source: .external, run: run, client: client)
    }
}
