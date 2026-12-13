import DeckCore
import Foundation

@MainActor
struct ToolContext {
    let stores: AgentStores
    let run: AgentRunID
    let observer: AgentToolObserver

    var ids: AgentIDs { stores.ids }
    var clock: AgentClock { stores.clock }
    var resolve: IDResolver { IDResolver(stores: stores) }
    var isLive: Bool { observer.isLive(run) }

    func begin(_ action: String, _ target: ActivityTarget? = nil) {
        observer.began(run, action, target)
    }
}
