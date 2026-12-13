import DeckCore
import Foundation

struct FocusSpot: Equatable {
    var area: FocusArea
    var item: FocusedItem?

    static func == (lhs: FocusSpot, rhs: FocusSpot) -> Bool {
        lhs.area == rhs.area && lhs.item?.target == rhs.item?.target
    }
}
