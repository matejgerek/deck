import DeckState

@MainActor
enum ShellCommands {
    static func register(
        in registry: CommandRegistry,
        hide: @escaping @MainActor () -> Void,
        openSettings: @escaping @MainActor () -> Void,
        quit: @escaping @MainActor () -> Void
    ) {
        var hideCmd = Command.key(.hideDeck, "Hide Deck", .escape, hint: true, perform: hide)
        hideCmd.hintTitle = "Hide"
        registry.register([
            hideCmd,
            .key(.openSettings, "Open settings", .character(","), .command, perform: openSettings),
            .key(.quitDeck, "Quit Deck", .character("q"), .command, perform: quit),
        ])
    }
}
