import Foundation

enum DoneLine {
    static let argument = "done"

    static let description = "Set it on the call that makes the command's last change: your final answer, written "
        + "as the system prompt asks. Deck shows it and ends the command once every change in this turn's calls "
        + "succeeded, so you get no turn after it. Leave it out when you still need to read or change something."

    static func checked(_ result: ToolResult) -> ToolResult {
        guard !result.isError, !result.isComplete else { return result }
        var flagged = result
        flagged.isError = true
        flagged.text += "\nNot every change was made, so your done line was not shown. Say in one line what happened."
        return flagged
    }
}
