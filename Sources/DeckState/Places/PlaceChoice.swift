import DeckCore
import Foundation

public struct PlaceChoice: Hashable, Sendable {
    public var place: TodoPlace
    public var title: String
    public var area: String?

    public init(place: TodoPlace, title: String, area: String? = nil) {
        self.place = place
        self.title = title
        self.area = area
    }

    public static let none = PlaceChoice(place: .noProjectOrArea, title: "No project or area")

    public var kind: PlaceKind {
        switch place {
        case .project: .project
        case .area: .area
        case .noProjectOrArea: .none
        }
    }

    public static func fallback(for todo: Todo) -> PlaceChoice {
        if let projectID = todo.projectID {
            return PlaceChoice(place: .project(projectID), title: todo.project ?? "Project", area: todo.area)
        }
        if let areaID = todo.areaID {
            return PlaceChoice(place: .area(areaID), title: todo.area ?? "Area")
        }
        return .none
    }

    var moveTitle: String? {
        place == .noProjectOrArea ? nil : title
    }
}
