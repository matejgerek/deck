import SwiftUI

private struct ColumnFocusKey: EnvironmentKey {
    static let defaultValue = ColumnFocus.none
}

extension EnvironmentValues {
    public var columnFocus: ColumnFocus {
        get { self[ColumnFocusKey.self] }
        set { self[ColumnFocusKey.self] = newValue }
    }
}
