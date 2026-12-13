import DeckCore
import Foundation

enum ActivityLogItem: Sendable {
    case event(ActivityEvent)
    case sync(toDisk: Bool, done: @Sendable () -> Void)
}
