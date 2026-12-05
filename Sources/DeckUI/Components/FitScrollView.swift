import SwiftUI

struct FitScrollView<Content: View>: View {
    private let content: Content

    init(@ViewBuilder content: () -> Content) {
        self.content = content()
    }

    var body: some View {
        FitHeightLayout {
            ScrollView { content }
                .scrollIndicators(.never)
        }
    }
}
