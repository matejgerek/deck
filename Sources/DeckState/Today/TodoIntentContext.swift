import DeckCore
import Foundation

struct TodoIntentContext {
    var event: String?
    var doneText: String?
    var properties: [String: ActivityValue] = [:]
}
