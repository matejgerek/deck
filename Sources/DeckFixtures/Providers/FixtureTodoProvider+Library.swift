import DeckCore
import Foundation

extension FixtureTodoProvider: TodoLibrary {
    public func places() async throws -> Places {
        throw FixtureError.notImplemented("places")
    }

    public func todos(matching query: TodoQuery) async throws -> [Todo] {
        throw FixtureError.notImplemented("todos matching a query")
    }

    public func createProject(_ draft: ProjectDraft) async throws -> ProjectID {
        throw FixtureError.notImplemented("create project")
    }

    public func apply(_ mutation: ProjectMutation, to project: ProjectID) async throws {
        throw FixtureError.notImplemented("project change")
    }
}
