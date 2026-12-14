import DeckState
import SwiftUI

struct AgentSetupRow: View {
    var kind: AgentSetupKind
    var model: SettingsModel

    var body: some View {
        LabeledContent {
            Button(model.copiedSetup == kind ? "Copied" : "Copy") { model.copySetup(kind) }
                .disabled(model.agentSetup.text(for: kind) == nil)
        } label: {
            Text(kind.title)
            Text(kind.hint)
            Text(model.agentSetup.text(for: kind) ?? "Deck can't find its own app")
                .font(TypeScale.setupCommand)
                .lineLimit(Metrics.setupCommandLines)
                .truncationMode(.middle)
                .textSelection(.enabled)
        }
    }
}
