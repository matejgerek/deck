import DeckCore
import Foundation

@MainActor
struct PlaceLoader {
    let context: ToolContext

    func index(problems: inout ProblemList) async -> PlaceIndex? {
        let library = context.stores.library
        do throws(AgentError) {
            let places = try await context.stores.read { try await library.places() }
            let index = PlaceIndex(places: places)
            index.register(in: context.ids)
            return index
        } catch {
            problems.lines.append("Couldn't read projects and areas from Things. \(error.sentence)")
            return nil
        }
    }
}
