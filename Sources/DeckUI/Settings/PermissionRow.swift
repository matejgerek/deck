import DeckState
import SwiftUI

struct PermissionRow: View {
    var permission: Permission
    var model: SettingsModel
    @Environment(\.openURL) private var openURL

    var body: some View {
        LabeledContent {
            HStack(spacing: Spacing.m) {
                SetupStatus(state: permission.state)
                action
            }
        } label: {
            Text(permission.kind.title)
            Text(permission.detail ?? permission.kind.purpose)
        }
    }

    @ViewBuilder private var action: some View {
        if permission.state == .undetermined, permission.kind.canRequest {
            Button("Allow…") { Task { await model.request(permission.kind) } }
                .disabled(model.requesting != nil)
        } else if permission.state != .granted, let url = permission.kind.settingsURL {
            Button("Open Settings") { openURL(url) }
        }
    }
}
