import Foundation

public struct PlaceSection: Identifiable, Hashable, Sendable {
    public var id: String
    public var title: String?
    public var options: [PlaceOption]
}
