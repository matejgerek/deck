import DeckState
import SwiftUI

struct SetupSettingsSection: View {
    var model: SettingsModel

    var body: some View {
        Section {
            ForEach(model.permissions) { PermissionRow(permission: $0, model: model) }
            ForEach(SecretKind.allCases) { kind in
                SecretRow(kind: kind, isStored: model.storedSecrets.contains(kind), model: model)
            }
            if let problem = model.secretProblem {
                Text(problem).foregroundStyle(.secondary)
            }
            LabeledContent {
                if model.claudePath == nil {
                    SetupStatus(state: .denied, title: "Not installed")
                } else {
                    SetupStatus(state: .granted, title: "Installed")
                }
            } label: {
                Text("Claude Code")
                Text(model.claudePath ?? "Not found. Install Claude Code to get to-dos from meetings")
            }
        } header: {
            Text("Setup")
        } footer: {
            Text("Deck checks again whenever you come back to this window.")
        }
    }
}
