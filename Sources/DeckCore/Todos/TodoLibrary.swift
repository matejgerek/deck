import Foundation

public protocol TodoLibrary: Sendable {
    func places() async throws -> Places
    func todos(matching query: TodoQuery) async throws -> [Todo]
    func createProject(_ draft: ProjectDraft) async throws -> ProjectID
    func apply(_ mutation: ProjectMutation, to project: ProjectID) async throws
}
