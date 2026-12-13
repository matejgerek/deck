import DeckCore
import Foundation

public struct PlaceRequest {
    public var header: String
    public var action: String
    var current: TodoPlace?
    var onPick: @MainActor (PlaceChoice) -> Void
    var onCancel: @MainActor () -> Void
}
