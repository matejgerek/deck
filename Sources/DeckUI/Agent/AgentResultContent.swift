import DeckState
import SwiftUI

struct AgentResultContent: View {
    @Environment(\.colorScheme) private var scheme
    @Environment(\.click) private var click
    var head: String?
    var text: String
    var note: String?
    var isDone: Bool
    var store: AgentStore

    var body: some View {
        let palette = Palette.current(scheme)
        marker(palette)
        line(palette)
            .font(TypeScale.agentResult)
            .foregroundStyle(palette.text)
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
        if store.canUndoRun {
            MeetingButton(title: "Undo", key: "⌘Z", height: Metrics.agentUndoButton) {
                click("actions.undo") { store.undo() }
            }
        }
    }

    @ViewBuilder
    private func marker(_ palette: Palette) -> some View {
        if isDone, head != nil {
            Image(systemName: "checkmark")
                .font(TypeScale.agentCheck)
                .foregroundStyle(palette.ok)
                .frame(width: Metrics.agentCheck, height: Metrics.agentCheck)
        } else {
            Circle()
                .fill(palette.hot)
                .frame(width: Metrics.agentFailedDot, height: Metrics.agentFailedDot)
        }
    }

    private func line(_ palette: Palette) -> Text {
        var result = Text("")
        if let head {
            result = Text("\(Text(head).font(TypeScale.agentResultHead)) ")
        }
        result = Text("\(result)\(text)")
        if let note {
            result = Text("\(result)\(Text(" · \(note)").foregroundStyle(palette.text3))")
        }
        return result
    }
}
