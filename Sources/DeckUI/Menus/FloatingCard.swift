import SwiftUI

struct FloatingCard: ViewModifier {
    var width: CGFloat
    var top: CGFloat
    var padding: CGFloat
    var dismiss: () -> Void

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(width: width, alignment: .leading)
            .modifier(PopoverBox())
            .padding(.top, top)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .modifier(ModalBackdrop(dismiss: dismiss))
    }
}
