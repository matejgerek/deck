import DeckState
import DeckUI
import SwiftUI

@MainActor
enum SnapshotAgentSteps {
    static func play(_ step: String, agent: AgentStore) async -> Bool {
        if step == "release" {
            agent.talkReleased()
            return true
        }
        if step.hasPrefix("wait:"), let milliseconds = Int(step.dropFirst("wait:".count)) {
            try? await Task.sleep(for: .milliseconds(milliseconds))
            return true
        }
        return false
    }

    @ViewBuilder
    static func pill(_ agent: AgentStore) -> some View {
        if ProcessInfo.processInfo.environment["DECK_SNAPSHOT_PILL"] != nil, AgentPill.shows(agent.shownPhase) {
            AgentPill(store: agent) {}.padding(.top, Spacing.pillTop)
        }
    }

    static func trace(_ step: String, agent: AgentStore, today: TodayStore, actions: ActionCenter) {
        guard ProcessInfo.processInfo.environment["DECK_SNAPSHOT_TRACE"] != nil else { return }
        let cursor = agent.cursor.map { "\($0.target.type.rawValue):\($0.target.id) “\($0.label)”" } ?? "-"
        let open = (today.currentList?.today ?? []).filter { !$0.isDone }.map(\.todo.title)
        print("[\(step)] \(agent.shownPhase) cursor=\(cursor) changes=\(agent.changes) canUndo=\(actions.canUndo)")
        print("    today: \(open.joined(separator: " | "))")
    }
}
