import DeckState
import Foundation

extension PlaceRecents {
    static let defaultsKey = "places.recent"

    static let defaults = PlaceRecents(
        load: { UserDefaults.standard.stringArray(forKey: defaultsKey) ?? [] },
        save: { UserDefaults.standard.set($0, forKey: defaultsKey) }
    )
}
