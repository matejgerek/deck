import Foundation

public protocol TodoProvider: Sendable {
    var changes: AsyncStream<Void> { get }
    var health: Health { get async }
    func today() async throws -> TodaySnapshot
    func apply(_ mutation: TodoMutation, to todo: TodoID) async throws
    func create(_ draft: TodoDraft) async throws -> TodoID
}
