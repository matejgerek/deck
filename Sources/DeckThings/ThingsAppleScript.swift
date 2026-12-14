import DeckCore
import Foundation

struct ThingsAppleScript: Sendable {
    var name: String
    var lines: [String]
    var arguments: [String] = []

    func run(timeout: TimeInterval = 8) async throws -> String {
        let body = ["on run argv", "tell application id \"com.culturedcode.ThingsMac\""] + lines + ["end tell", "end run"]
        let result = try await ThingsProcess.run(
            "/usr/bin/osascript",
            body.flatMap { ["-e", $0] } + ["--"] + arguments,
            timeout: timeout
        )
        if result.timedOut { throw ThingsError.appleScriptTimedOut }
        guard result.status == 0 else { throw ThingsError.appleScriptFailed(code: Self.errorCode(result.errorOutput)) }
        return result.output
    }

    private static func errorCode(_ message: String) -> Int {
        guard let open = message.lastIndex(of: "("), let close = message.lastIndex(of: ")"), open < close else { return 0 }
        return Int(message[message.index(after: open)..<close]) ?? 0
    }

    static func trash(_ id: String) -> ThingsAppleScript {
        ThingsAppleScript(name: "trash", lines: ["move to do id (item 1 of argv) to list \"Trash\""], arguments: [id])
    }

    static func makeTag(_ name: String) -> ThingsAppleScript {
        ThingsAppleScript(name: "make tag", lines: ["make new tag with properties {name:item 1 of argv}"], arguments: [name])
    }

    static func fallback(for mutation: TodoMutation, of state: ThingsTodoState, today: Day) -> ThingsAppleScript? {
        let todo = "to do id (item 1 of argv)"
        let id = state.uuid
        switch mutation {
        case .complete: return ThingsAppleScript(name: "complete", lines: ["set status of \(todo) to completed"], arguments: [id])
        case .reopen: return ThingsAppleScript(name: "reopen", lines: ["set status of \(todo) to open"], arguments: [id])
        case .cancel: return ThingsAppleScript(name: "cancel", lines: ["set status of \(todo) to canceled"], arguments: [id])
        case .trash: return trash(id)
        case let .move(place): return move(state, to: place)
        case let .schedule(when, reminder):
            guard reminder == nil || when == .someday || when == .anytime else { return nil }
            return schedule(when, of: id, today: today)
        case let .edit(edit):
            guard edit.appendChecklist == nil else { return nil }
            return self.edit(edit, of: id)
        }
    }

    private static func move(_ state: ThingsTodoState, to place: TodoPlace) -> ThingsAppleScript? {
        let todo = "to do id (item 1 of argv)"
        let detach = state.project != nil || state.heading != nil ? ["delete project of \(todo)"] : []
        switch place {
        case .noProjectOrArea:
            let lines = detach + (state.area != nil ? ["delete area of \(todo)"] : [])
            return ThingsAppleScript(name: "move out", lines: lines, arguments: [state.uuid])
        case let .area(area):
            let lines = detach + ["set area of \(todo) to area id (item 2 of argv)"]
            return ThingsAppleScript(name: "move to area", lines: lines, arguments: [state.uuid, area.rawValue])
        case let .project(project, nil) where !state.isProject:
            let lines = ["set project of \(todo) to project id (item 2 of argv)"]
            return ThingsAppleScript(name: "move to project", lines: lines, arguments: [state.uuid, project.rawValue])
        case .project:
            return nil
        }
    }

    private static func schedule(_ when: TodoSchedule, of id: String, today: Day) -> ThingsAppleScript? {
        let todo = "to do id (item 1 of argv)"
        switch when {
        case .today: return ThingsAppleScript(name: "today", lines: ["move \(todo) to list \"Today\""], arguments: [id])
        case .evening: return nil
        case .someday: return ThingsAppleScript(name: "someday", lines: ["move \(todo) to list \"Someday\""], arguments: [id])
        case .anytime: return ThingsAppleScript(name: "anytime", lines: ["move \(todo) to list \"Anytime\""], arguments: [id])
        case .tomorrow:
            return ThingsAppleScript(name: "tomorrow", lines: ["schedule \(todo) for (current date) + 1 * days"], arguments: [id])
        case let .date(day) where day <= today:
            return ThingsAppleScript(name: "today", lines: ["move \(todo) to list \"Today\""], arguments: [id])
        case let .date(day):
            return ThingsAppleScript(
                name: "date",
                lines: dateLines(day) + ["schedule \(todo) for d"],
                arguments: [id]
            )
        }
    }

    private static func edit(_ edit: TodoEdit, of id: String) -> ThingsAppleScript {
        let todo = "to do id (item 1 of argv)"
        var lines: [String] = [], arguments = [id]
        if let title = edit.title {
            arguments.append(title)
            lines.append("set name of \(todo) to item \(arguments.count) of argv")
        }
        if let notes = edit.notes {
            arguments.append(notes)
            lines.append("set notes of \(todo) to item \(arguments.count) of argv")
        }
        if let more = edit.appendNotes {
            arguments.append(more)
            let item = "item \(arguments.count) of argv"
            // Runs after a URL append that wasn't confirmed in time; if that one landed, appending again would double it.
            lines += [
                "set n to notes of \(todo)",
                "if n is \"\" then",
                "set notes of \(todo) to \(item)",
                "else if n does not end with \(item) then",
                "set notes of \(todo) to n & linefeed & \(item)",
                "end if",
            ]
        }
        if let tags = edit.tags {
            arguments.append(tags.joined(separator: ", "))
            lines.append("set tag names of \(todo) to item \(arguments.count) of argv")
        }
        switch edit.deadline {
        case nil: break
        case .clear: lines.append("delete due date of \(todo)")
        case let .set(day): lines += dateLines(day) + ["set due date of \(todo) to d"]
        }
        return ThingsAppleScript(name: "edit", lines: lines, arguments: arguments)
    }

    private static func dateLines(_ day: Day) -> [String] {
        [
            "set d to current date",
            "set time of d to 0",
            "set day of d to 1",
            "set year of d to \(day.year)",
            "set month of d to \(day.month)",
            "set day of d to \(day.day)",
        ]
    }
}
