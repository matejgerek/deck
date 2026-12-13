import DeckState
import SwiftUI

struct GeneralSettingsSection: View {
    var model: SettingsModel
    @Environment(\.openURL) private var openURL

    var body: some View {
        Section("General") {
            Picker("Show and hide Deck", selection: Bindable(model.settings).hotKey) {
                ForEach(presets) { Text($0.label).tag($0) }
            }
            if let problem = model.hotKeyProblem {
                Text(problem).foregroundStyle(.secondary)
            }
            Picker("Appearance", selection: Bindable(model.settings).appearance) {
                ForEach(Appearance.allCases) { Text($0.title).tag($0) }
            }
            .pickerStyle(.segmented)
            TextField(
                "Your name in transcripts",
                text: Bindable(model.settings).userName,
                prompt: Text(AppSettings.defaultUserName ?? "Me")
            )
            Toggle("Remove filler words from transcripts", isOn: Bindable(model.settings).removeFillers)
                .help("Drops “ehm”, “hm”, “uh” and similar sounds from new transcripts")
            Toggle("Voice commands", isOn: Bindable(model.settings).voiceCommands)
                .help("Hold ⌘D in Deck and say what to change")
            Picker("Voice command language", selection: Bindable(model.settings).voiceLocale) {
                ForEach(locales, id: \.self) { Text(Locale.current.localizedString(forIdentifier: $0) ?? $0).tag($0) }
            }
            .disabled(!model.settings.voiceCommands)
            Toggle("Open Deck when you log in", isOn: launchAtLogin)
                .disabled(model.loginItem == .developmentBuild)
            if model.loginItem == .developmentBuild {
                Text("Only the installed Deck opens at login").foregroundStyle(.secondary)
            }
            if model.loginItem == .needsApproval {
                HStack {
                    Text("Allow Deck in Login Items to finish").foregroundStyle(.secondary)
                    Spacer()
                    Button("Open Login Items") {
                        if let url = URL(string: "x-apple.systempreferences:com.apple.LoginItems-Settings.extension") {
                            openURL(url)
                        }
                    }
                }
            }
            if let problem = model.loginItemProblem {
                Text(problem).foregroundStyle(.secondary)
            }
        }
    }

    private var presets: [HotKey] {
        HotKey.presets.contains(model.settings.hotKey) ? HotKey.presets : HotKey.presets + [model.settings.hotKey]
    }

    private var locales: [String] {
        let all = AppSettings.voiceLocales
        return all.contains(model.settings.voiceLocale) ? all : all + [model.settings.voiceLocale]
    }

    private var launchAtLogin: Binding<Bool> {
        Binding(
            get: { model.loginItem == .enabled || model.loginItem == .needsApproval },
            set: { model.setLaunchAtLogin($0) }
        )
    }
}
