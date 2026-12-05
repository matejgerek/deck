import SwiftUI

private struct OverlayTopKey: EnvironmentKey {
    static let defaultValue: CGFloat = Metrics.overlayTop
}

extension EnvironmentValues {
    public var overlayTop: CGFloat {
        get { self[OverlayTopKey.self] }
        set { self[OverlayTopKey.self] = newValue }
    }
}
