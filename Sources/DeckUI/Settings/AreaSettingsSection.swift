import DeckCore
import DeckState
import SwiftUI

struct AreaSettingsSection: View {
    var model: SettingsModel

    var body: some View {
        Section {
            if model.areas.isEmpty {
                Text("No Things areas yet").foregroundStyle(.secondary)
            } else {
                ForEach(model.areas) { area in
                    Toggle(area.title, isOn: shown(area.id))
                }
                Toggle("No area", isOn: Bindable(model.settings).showsNoArea)
            }
        } header: {
            Text("Open work")
        } footer: {
            Text(
                "Deck shows open to-dos from these Things areas. \"No area\" covers to-dos and projects outside any area. "
                    + "The others stay in Things, untouched."
            )
                .foregroundStyle(.secondary)
        }
    }

    private func shown(_ id: AreaID) -> Binding<Bool> {
        Binding(
            get: { model.settings.isShown(area: id) },
            set: { model.setShown($0, area: id) }
        )
    }
}
