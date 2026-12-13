import Foundation

struct RetryEntry {
    var handler: @MainActor () -> Void
    var event: String?
}
