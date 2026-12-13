import Foundation

public struct PlaceRecents: Sendable {
    let load: @MainActor @Sendable () -> [String]
    let save: @MainActor @Sendable ([String]) -> Void

    public init(load: @escaping @MainActor @Sendable () -> [String], save: @escaping @MainActor @Sendable ([String]) -> Void) {
        self.load = load
        self.save = save
    }

    public static let none = PlaceRecents(load: { [] }, save: { _ in })
}
