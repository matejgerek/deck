import Foundation

extension PlacePickerStore {
    public func register(in registry: CommandRegistry) {
        var pick = command("places.pick", "Pick", KeyShortcut(.enter), hints: true) { $0.pick() }
        pick.liveHintTitle = { [weak self] in self?.request?.action ?? "Pick" }
        registry.register([
            pick,
            command("places.cancel", "Cancel", KeyShortcut(.escape), hints: true) { $0.cancel() },
            command("places.down", "Next", KeyShortcut(.down)) { $0.move(by: 1) },
            command("places.up", "Previous", KeyShortcut(.up)) { $0.move(by: -1) },
        ])
    }

    private func command(
        _ id: String,
        _ title: String,
        _ shortcut: KeyShortcut,
        hints: Bool = false,
        _ perform: @escaping @MainActor (PlacePickerStore) -> Void
    ) -> Command {
        Command(
            id: CommandID(id),
            title: title,
            shortcut: shortcut,
            layer: .placePicker,
            showsInHints: hints,
            perform: { [weak self] in
                guard let self else { return }
                perform(self)
            }
        )
    }
}
