import DeckCore
import Foundation

struct ProjectChangeInput: Decodable {
    var id: String
    var status: String?
    var when: String?
    var title: String?
    var notes: String?
    var deadline: DeadlineInput?
    var area: String?

    private enum CodingKeys: String, CodingKey {
        case id, status, when, title, notes, deadline, area
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        status = try container.decodeIfPresent(String.self, forKey: .status)
        when = try container.decodeIfPresent(String.self, forKey: .when)
        title = try container.decodeIfPresent(String.self, forKey: .title)
        notes = try container.decodeIfPresent(String.self, forKey: .notes)
        deadline = try DeadlineInput.decode(container, key: .deadline)
        area = try container.decodeIfPresent(String.self, forKey: .area)
    }
}
