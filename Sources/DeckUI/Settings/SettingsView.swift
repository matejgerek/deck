import DeckState
import SwiftUI

public struct SettingsView: View {
    @Environment(\.colorScheme) private var scheme
    private let model: SettingsModel

    public init(model: SettingsModel) {
        self.model = model
    }

    public var body: some View {
        Form {
            SetupSettingsSection(model: model)
            GeneralSettingsSection(model: model)
            AgentsSettingsSection(model: model)
            AreaSettingsSection(model: model)
            CalendarSettingsSection(model: model)
            SpendingSettingsSection(spending: model.spending)
        }
        .formStyle(.grouped)
        .frame(width: Metrics.settingsWidth, height: Metrics.settingsHeight)
        .environment(\.palette, Palette.current(scheme))
    }
}
