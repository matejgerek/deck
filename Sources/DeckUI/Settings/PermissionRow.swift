import DeckState
import SwiftUI

struct PermissionRow: View {
    var permission: Permission
    @Environment(\.openURL) private var openURL

    var body: some View {
        LabeledContent(permission.kind.title) {
            HStack {
                Text(permission.state.title).foregroundStyle(.secondary)
                if permission.state != .granted, let url = permission.kind.settingsURL {
                    Button("Open Settings") { openURL(url) }
                }
            }
        }
    }
}
