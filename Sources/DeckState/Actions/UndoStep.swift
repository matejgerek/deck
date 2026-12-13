import Foundation

struct UndoStep {
    var handler: @MainActor () -> Void
    var event: String?
    var corr: String?
    var at: Date
}
