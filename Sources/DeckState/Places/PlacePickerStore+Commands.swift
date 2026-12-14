import Foundation

extension PlacePickerStore {
    public func register(in registry: CommandRegistry) {
        var pick = Command.key("places.pick", "Pick", .enter, layer: .placePicker, hint: true) { [weak self] in self?.pick() }
        pick.liveHintTitle = { [weak self] in self?.request?.action ?? "Pick" }
        registry.register([
            pick,
            .key("places.cancel", "Cancel", .escape, layer: .placePicker, hint: true) { [weak self] in self?.cancel() },
            .key("places.down", "Next", .down, layer: .placePicker) { [weak self] in self?.move(by: 1) },
            .key("places.up", "Previous", .up, layer: .placePicker) { [weak self] in self?.move(by: -1) },
        ])
    }
}
