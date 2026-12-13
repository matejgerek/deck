import DeckCore
import Foundation

extension ActivityTracker {
    public func watchSelection(in area: FocusArea, _ selected: @escaping @MainActor () -> FocusedItem?) {
        selections[area] = selected
    }

    public func focusedItem() -> FocusedItem? {
        currentSpot()?.item
    }

    public func flushFocus() {
        settleTask?.cancel()
        settleTask = nil
        guard let moved = pending else { return }
        pending = nil
        guard let spot = currentSpot(), spot != settled else { return }
        let from = settled
        settled = spot
        var properties: [String: ActivityValue] = ["area": .string(spot.area.name), "steps": .int(moved.steps)]
        if let from { properties["from_area"] = .string(from.area.name) }
        log(
            "focus.changed",
            .attention,
            target: spot.item?.target,
            label: spot.item?.title,
            origin: moved.origin,
            p: properties
        )
    }

    public func noteFocus() {
        guard session != nil, let spot = currentSpot() else { return }
        guard spot != (pending?.last ?? settled) else { return }
        var moved = pending ?? PendingFocus(steps: 0, last: spot, origin: nil)
        moved.steps += 1
        moved.last = spot
        moved.origin = ActivityOrigin.current ?? moved.origin
        pending = moved
        settleTask?.cancel()
        let delay = settleDelay
        settleTask = Task { [weak self] in
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            self?.flushFocus()
        }
    }

    func resetFocus() {
        settleTask?.cancel()
        settleTask = nil
        pending = nil
        settled = currentSpot()
    }

    func layerEntered(_ layer: FocusLayer) {
        layerTimes[layer] = now()
        log("layer.entered", .attention, p: ["layer": .string(layer.name)])
    }

    func layerLeft(_ layer: FocusLayer, cancelled: Bool) {
        var properties: [String: ActivityValue] = ["layer": .string(layer.name), "ended": cancelled ? "cancelled" : "done"]
        if let entered = layerTimes.removeValue(forKey: layer) {
            properties["dwell_ms"] = .int(milliseconds(since: entered))
        }
        log("layer.left", .attention, p: properties)
    }

    func layersReset() {
        layerTimes = [:]
    }

    private func currentSpot() -> FocusSpot? {
        guard let focus else { return nil }
        return FocusSpot(area: focus.area, item: selections[focus.area]?())
    }
}
