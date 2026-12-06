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
        isPresented = true
        summonCount += 1
        for handler in summonHandlers {
            handler()
        }
    }

    public func dismiss() {
        isPresented = false
    }

    public func onSummon(_ handler: @escaping @MainActor () -> Void) {
        summonHandlers.append(handler)
    }
}
