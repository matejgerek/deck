import DeckCore
import Foundation

struct ProbeOutput<Content: Encodable>: Encodable {
    var health: Health
    var content: Content?
    var error: String?
}
