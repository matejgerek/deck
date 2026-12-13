import DeckCore
import Foundation

struct FixtureTodoContent: Sendable {
    var todos: [Todo] = []
    var areas: [Area] = []
    var projects: [Project] = []
    var inbox: Set<TodoID> = []
    var logged: Set<TodoID> = []
}
