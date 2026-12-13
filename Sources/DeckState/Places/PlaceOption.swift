import Foundation

public struct PlaceOption: Identifiable, Hashable, Sendable {
    public var id: String
    public var choice: PlaceChoice
    public var isIndented: Bool
    public var note: String?
    public var isCurrent: Bool
}
