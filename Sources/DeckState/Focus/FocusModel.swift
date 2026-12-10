import Foundation
import Observation

@MainActor
@Observable
public final class FocusModel {
    public var area: FocusArea = .today
    public private(set) var layers: [FocusLayer] = [.board]
    public private(set) var isPresented = false
    public private(set) var summonCount = 0
    @ObservationIgnored private var summonHandlers: [@MainActor () -> Void] = []
    @ObservationIgnored private var dismissHandlers: [@MainActor () -> Void] = []
    @ObservationIgnored var selectable: [FocusArea: @MainActor () -> Bool] = [:]
    @ObservationIgnored var watchesSelectable = false

    public init() {}

    public var layer: FocusLayer { layers.last ?? .board }

    public func push(_ layer: FocusLayer) {
        layers.append(layer)
    }

    @discardableResult
    public func backOut() -> Bool {
        guard layers.count > 1 else { return false }
        layers.removeLast()
        return true
    }

    public func remove(_ layer: FocusLayer) {
        guard layer != .board else { return }
        layers.removeAll { $0 == layer }
    }

    public func reset() {
        layers = [.board]
        area = .today
    }

    public func summon() {
        reset()
        settle()
        if !watchesSelectable {
            watchesSelectable = true
            watchSelectable()
        }
        isPresented = true
        summonCount += 1
        for handler in summonHandlers {
            handler()
        }
    }

    public func dismiss() {
        isPresented = false
        for handler in dismissHandlers {
            handler()
        }
    }

    public func onSummon(_ handler: @escaping @MainActor () -> Void) {
        summonHandlers.append(handler)
    }

    // The next summon resets every layer, so state that owns one winds itself down here.
    public func onDismiss(_ handler: @escaping @MainActor () -> Void) {
        dismissHandlers.append(handler)
    }
}
