import DeckState
import SwiftUI

struct SetupStatus: View {
    var state: PermissionState
    var title: String?

    var body: some View {
        Label(title ?? state.title, systemImage: symbol)
            .symbolRenderingMode(.multicolor)
            .foregroundStyle(.secondary)
    }

    private var symbol: String {
        switch state {
        case .granted: "checkmark.circle.fill"
        case .denied: "exclamationmark.triangle.fill"
        case .undetermined: "circle.dashed"
        case .unknown: "questionmark.circle"
        }
    }
}
