import DeckCore
import Foundation

extension AgentStore {
    public func register(in registry: CommandRegistry) {
        registry.register([
            Command(
                id: Self.talkCommand,
                title: "Talk",
                shortcut: KeyShortcut(.character("d"), modifiers: .command),
                showsInHints: true,
                perform: { [weak self] in self?.talkPressed() }
            ),
            Command(
                id: Self.stopCommand,
                title: "Stop",
                shortcut: KeyShortcut(.escape),
                showsInHints: true,
                isAvailable: { [weak self] in self?.phase.isBusy ?? false },
                perform: { [weak self] in self?.stop() }
            ),
        ])
    }
}
