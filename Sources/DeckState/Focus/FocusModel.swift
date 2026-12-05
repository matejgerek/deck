import Foundation
import Observation

@MainActor
@Observable
public final class FocusModel {
    public var area: FocusArea = .today
    public private(set) var layers: [FocusLayer] = [.board]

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

    public func reset() {
        layers = [.board]
        area = .today
    }
}
