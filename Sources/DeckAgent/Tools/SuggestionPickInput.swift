import Foundation

struct SuggestionPickInput: Decodable {
    var id: String
    var title: String?
    var project: String?

    private enum CodingKeys: String, CodingKey {
        case id, title, project
    }

    init(from decoder: any Decoder) throws {
        if let id = try? decoder.singleValueContainer().decode(String.self) {
            self.id = id
            return
        }
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        title = try container.decodeIfPresent(String.self, forKey: .title)
        project = try container.decodeIfPresent(String.self, forKey: .project)
    }
}
