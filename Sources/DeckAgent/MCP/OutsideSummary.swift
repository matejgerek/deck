import Foundation

enum OutsideSummary {
    static func text(client: String, tool: String, count: Int) -> String {
        let (verb, noun) = phrase(tool)
        return "\(client): \(verb) \(noun.plural(count))"
    }

    private static func phrase(_ tool: String) -> (verb: String, noun: String) {
        switch tool {
        case "add_todos": ("added", "to-do")
        case "update_todos": ("changed", "to-do")
        case "add_projects": ("added", "project")
        case "update_projects": ("changed", "project")
        case "review_suggestions": ("handled", "suggested to-do")
        case "block_time": ("blocked time for", "to-do")
        default: ("made", "change")
        }
    }
}
