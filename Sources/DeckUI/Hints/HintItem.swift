import SwiftUI

struct HintItem: View {
    var key: String
    var title: String

    var body: some View {
        HStack(spacing: Spacing.s) {
            Keycap(key)
            Text(title)
        }
        .fixedSize()
    }
}
