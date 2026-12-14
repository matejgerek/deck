import SwiftUI

struct AgentListeningContent: View {
    @Environment(\.palette) private var palette
    var partial: String

    var body: some View {
        AgentLevelBars()
        HStack(spacing: Spacing.xxs) {
            Text(partial.isEmpty ? " " : partial)
                .font(TypeScale.console)
                .foregroundStyle(palette.text)
                .lineLimit(1)
                .truncationMode(.head)
            AgentCaret()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(partial.isEmpty ? "Listening" : "Listening: \(partial)")
        HStack(spacing: Spacing.s) {
            Text("release")
            Keycap("⌘D")
        }
        .font(TypeScale.agentHint)
        .foregroundStyle(palette.text2)
        .fixedSize()
    }
}
