import DeckState

@MainActor
enum ShellCommands {
    static func register(
        in registry: CommandRegistry,
        focus: FocusModel,
        hide: @escaping @MainActor () -> Void,
        openSettings: @escaping @MainActor () -> Void,
        quit: @escaping @MainActor () -> Void
    ) {
        registry.register([
            Command(
                id: .hideDeck,
                title: "Hide Deck",
                shortcut: KeyShortcut(.escape),
                showsInHints: true,
                hintTitle: "Hide"
            ) {
                if !focus.backOut() {
                    hide()
                }
            },
            Command(
                id: .openSettings,
                title: "Open settings",
                shortcut: KeyShortcut(.character(","), modifiers: .command),
                perform: openSettings
            ),
            Command(
                id: .quitDeck,
                title: "Quit Deck",
                shortcut: KeyShortcut(.character("q"), modifiers: .command),
                perform: quit
            ),
        ])
    }
}
