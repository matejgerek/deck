import Foundation

struct TodayCursors {
    let order: [TodayCursor]
    let position: [TodayCursor: Int]
    let showsOlder: Bool
    let showsDone: Bool

    init(order: [TodayCursor], showsOlder: Bool, showsDone: Bool) {
        self.order = order
        position = Dictionary(order.enumerated().map { ($1, $0) }, uniquingKeysWith: { first, _ in first })
        self.showsOlder = showsOlder
        self.showsDone = showsDone
    }
}
