import DeckCore
import Foundation

struct AgentStep {
    var action: String
    var target: ActivityTarget?
    var isOpen = true
}
