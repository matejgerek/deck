import DeckState
import SwiftUI

public struct SettingsView: View {
    private let model: SettingsModel

    public init(model: SettingsModel) {
        self.model = model
    }

    public var body: some View {
        Form {
            GeneralSettingsSection(model: model)
            CalendarSettingsSection(model: model)
            Section("Keys") {
                ForEach(SecretKind.allCases) { kind in
                    SecretRow(kind: kind, isStored: model.storedSecrets.contains(kind), model: model)
                }
                if let problem = model.secretProblem {
                    Text(problem).foregroundStyle(.secondary)
                }
            }
            Section("Permissions") {
                ForEach(model.permissions) { PermissionRow(permission: $0) }
            }
        }
        .formStyle(.grouped)
        .frame(width: Metrics.settingsWidth, height: Metrics.settingsHeight)
    }
}
