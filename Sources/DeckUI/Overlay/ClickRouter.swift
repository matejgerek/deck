import DeckCore
import DeckState
import SwiftUI

public struct ClickRouter: Sendable {
    private let registry: CommandRegistry?

    public init(registry: CommandRegistry?) {
        self.registry = registry
    }

    @MainActor
    func callAsFunction(_ id: String, _ action: @MainActor () -> Void) {
        guard let registry else {
            action()
            return
        }
        registry.run(CommandID(id), source: .click, action)
    }
}
