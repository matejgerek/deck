import AppKit
import DeckAgent
import DeckAgentIO
import DeckState
import Foundation

extension AppDelegate {
    func agentParts(
        _ composition: Composition,
        _ board: Board,
        _ meetings: MeetingsWiring,
        _ settings: AppSettings,
        _ tracking: (focus: FocusModel, activity: ActivityTracker, moves: RecentMoves)
    ) -> AgentParts {
        AgentParts(
            board: board,
            meetings: meetings,
            sources: AgentSources(library: composition.todos, calendar: composition.calendar, pipeline: composition.pipeline),
            focus: tracking.focus,
            activity: tracking.activity,
            moves: tracking.moves,
            now: composition.now,
            locale: { Locale(identifier: settings.voiceLocale) },
            isEnabled: { settings.voiceCommands },
            outsideEnabled: { settings.outsideAgents }
        )
    }

    func makeAgent(_ parts: AgentParts, _ registry: CommandRegistry) -> AgentStore {
        let isDemo = options.fixtures != nil && BuildFlavor.isDevelopment && !options.liveAgent
        let outside = isDemo ? nil : AgentSocketServer(url: AgentSocket.url(bundleID: BuildFlavor.bundleID))
        let agent = isDemo ? AgentWiring.demo(parts) : AgentWiring.live(parts, outside: outside)
        outsideSocket = outside
        if let outside {
            Watch.changes(of: parts.outsideEnabled, perform: { outside.setEnabled($0) })
        }
        // Registered before the shell commands so esc stops a run instead of hiding Deck.
        agent.register(in: registry)
        self.agent = agent
        agentKeys = AgentKeyMonitor(agent: agent, registry: registry)
        agentPill = AgentPillController(agent: agent, recording: parts.meetings.recording, focus: parts.focus) { [weak self] in
            self?.overlay?.show(via: "pill", source: .click)
        }
        return agent
    }
}
