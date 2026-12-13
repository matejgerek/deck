import Foundation

@MainActor
struct MenuCommands {
    var prefix: String
    var layer: FocusLayer
    var menu: @MainActor () -> (any OptionMenu)?
    var move: @MainActor (Int) -> Void
    var pick: @MainActor (Int) -> Void
    var cancel: @MainActor () -> Void

    var commands: [Command] {
        let count = count
        let menu = menu
        let pick = pick
        let pickHint: @MainActor () -> String = { "1–\(max(1, min(9, count())))" }
        return [
            numbered(1, showsInHints: true, hint: pickHint),
            command("down", "Move", KeyShortcut(.down), hints: true, hintKey: "↑↓") { [move] in move(1) },
            command("up", "Move up", KeyShortcut(.up)) { [move] in move(-1) },
            command("down.j", "Move", KeyShortcut(.character("j"))) { [move] in move(1) },
            command("up.k", "Move up", KeyShortcut(.character("k"))) { [move] in move(-1) },
            command("confirm", "Confirm", KeyShortcut(.enter), hints: true) {
                if let selected = menu()?.selected { pick(selected) }
            },
            command("cancel", "Back", KeyShortcut(.escape), hints: true, perform: cancel),
        ] + (2...9).map { numbered($0) }
    }

    private var count: @MainActor () -> Int {
        let menu = menu
        return { menu()?.options.count ?? 0 }
    }

    private func numbered(_ number: Int, showsInHints: Bool = false, hint: (@MainActor () -> String)? = nil) -> Command {
        let count = count
        let pick = pick
        return Command(
            id: CommandID("\(prefix).pick\(number)"),
            title: "Pick",
            shortcut: KeyShortcut(.character(Character(String(number)))),
            layer: layer,
            showsInHints: showsInHints,
            liveHintKey: hint,
            isAvailable: { number <= count() },
            perform: { pick(number - 1) }
        )
    }

    private func command(
        _ id: String,
        _ title: String,
        _ shortcut: KeyShortcut,
        hints: Bool = false,
        hintKey: String? = nil,
        perform: @escaping @MainActor () -> Void
    ) -> Command {
        Command(
            id: CommandID("\(prefix).\(id)"),
            title: title,
            shortcut: shortcut,
            layer: layer,
            showsInHints: hints,
            hintKey: hintKey,
            perform: perform
        )
    }
}
