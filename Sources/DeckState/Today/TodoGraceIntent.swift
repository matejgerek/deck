import DeckCore
import Foundation

struct TodoGraceIntent {
    var write: UUID
    var corr: String
    var origin: ActivityOrigin?
    var properties: [String: ActivityValue]
}
