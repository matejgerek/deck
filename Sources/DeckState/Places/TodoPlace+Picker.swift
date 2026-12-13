import DeckCore
import Foundation

extension TodoPlace {
    var ignoringHeading: TodoPlace {
        if case let .project(id, _) = self { return .project(id) }
        return self
    }

    var key: String? {
        switch self {
        case let .project(id, _): "project:\(id.rawValue)"
        case let .area(id): "area:\(id.rawValue)"
        case .noProjectOrArea: nil
        }
    }

    init?(key: String) {
        if key.hasPrefix("project:") {
            self = .project(ProjectID(String(key.dropFirst("project:".count))))
        } else if key.hasPrefix("area:") {
            self = .area(AreaID(String(key.dropFirst("area:".count))))
        } else {
            return nil
        }
    }
}
