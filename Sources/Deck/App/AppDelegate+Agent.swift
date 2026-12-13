import AppKit
import DeckState

extension AppDelegate {
    func makeAgent(
        _ board: Board,
        _ meetings: MeetingsWiring,
        _ settings: AppSettings,
        _ focus: FocusModel,
        _ activity: ActivityTracker,
        _ registry: CommandRegistry
    ) -> AgentStore {
        let agent = AgentWiring.make(
            demo: options.fixtures != nil && BuildFlavor.isDevelopment,
            board: board,
            recording: meetings.recording,
            settings: settings,
            focus: focus,
            activity: activity
        )
        // Registered before the shell commands so esc stops a run instead of hiding Deck.
        agent.register(in: registry)
        agentKeys = AgentKeyMonitor(agent: agent, registry: registry)
        agentPill = AgentPillController(agent: agent, recording: meetings.recording, focus: focus) { [weak self] in
            self?.overlay?.show(via: "pill", source: .click)
        }
        return agent
    }
}
