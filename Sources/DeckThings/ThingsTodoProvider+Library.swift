import DeckCore
import Foundation

extension ThingsTodoProvider: TodoLibrary {
    public func places() async throws -> Places {
        throw ThingsError.notImplemented("places")
    }

    public func todos(matching query: TodoQuery) async throws -> [Todo] {
        throw ThingsError.notImplemented("todos matching a query")
    }

    public func createProject(_ draft: ProjectDraft) async throws -> ProjectID {
        throw ThingsError.notImplemented("create project")
    }

    public func apply(_ mutation: ProjectMutation, to project: ProjectID) async throws {
        throw ThingsError.notImplemented("project change")
    }
}
