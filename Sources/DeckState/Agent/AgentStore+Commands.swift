import DeckCore
import Foundation

extension AgentStore {
    public func register(in registry: CommandRegistry) {
        registry.register([
            .key(Self.talkCommand, "Talk", .character("d"), .command, hint: true) { [weak self] in self?.talkPressed() },
            .key(Self.stopCommand, "Stop", .escape, hint: true,
                 when: { [weak self] in self?.phase.isBusy ?? false }, perform: { [weak self] in self?.stop() }),
        ])
    }
}
