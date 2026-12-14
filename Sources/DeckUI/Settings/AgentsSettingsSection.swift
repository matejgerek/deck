import DeckState
import SwiftUI

struct AgentsSettingsSection: View {
    var model: SettingsModel

    var body: some View {
        Section {
            Toggle("Let other apps use Deck", isOn: Bindable(model.settings).outsideAgents)
                .help("Your agents can read and change your to-dos, calendar and meetings through Deck while it runs")
            Group {
                ForEach(AgentSetupKind.allCases) { AgentSetupRow(kind: $0, model: model) }
                LabeledContent {
                    Button("Add to Claude Desktop") { Task { await model.addToClaudeDesktop() } }
                        .disabled(model.isAddingToDesktop || model.agentSetup.executable == nil)
                } label: {
                    Text("Claude Desktop")
                    Text(model.desktopProblem ?? "Opens Claude Desktop to install Deck as an extension")
                }
            }
            .disabled(!model.settings.outsideAgents)
        } header: {
            Text("Use Deck from your agents")
        } footer: {
            Text("Claude Code, Claude Desktop, Codex and Cursor use Deck's tools while Deck runs and open it when needed. "
                + "Their changes show in Deck, and ⌘Z in Deck undoes the latest one.")
        }
    }
}
