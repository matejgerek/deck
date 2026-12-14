import AppKit
import DeckState

extension AgentSetup {
    static var live: AgentSetup {
        let executable = Bundle.main.executablePath
        return AgentSetup(
            executable: executable,
            serverName: BuildFlavor.serverName,
            copy: { text in
                NSPasteboard.general.clearContents()
                NSPasteboard.general.setString(text, forType: .string)
            },
            addToClaudeDesktop: {
                guard let executable else { return "Deck can't find its own app" }
                return await ClaudeDesktopBundle.add(executable: executable)
            }
        )
    }
}
