import SwiftUI

struct FailureLine: View {
    @Environment(\.palette) private var palette
    var text: String
    var retry: () -> Void

    var body: some View {
        HStack(spacing: Spacing.m) {
            Text(text)
                .font(TypeScale.note)
                .foregroundStyle(palette.warn)
                .lineLimit(2)
            Spacer(minLength: .zero)
            MeetingButton(title: "Retry", key: "⇧R", height: Metrics.compactButton, font: TypeScale.compactButton, action: retry)
        }
        .padding(.horizontal, Spacing.l)
        .padding(.vertical, Spacing.xs)
    }
}
