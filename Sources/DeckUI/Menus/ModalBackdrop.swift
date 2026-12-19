import SwiftUI

struct ModalBackdrop: ViewModifier {
    var dismiss: () -> Void

    func body(content: Content) -> some View {
        content
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background {
                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture(perform: dismiss)
                    .accessibilityHidden(true)
                    .ignoresSafeArea()
            }
    }
}
