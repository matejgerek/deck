import DeckCore
import Foundation

struct TodoChangeInput: Decodable {
    var id: String
    var status: String?
    var when: String?
    var title: String?
    var notes: String?
    var appendNotes: String?
    var tags: [String]?
    var deadline: DeadlineInput?
    var addChecklist: [String]?
    var project: String?
    var area: String?
    var heading: String?

    private enum CodingKeys: String, CodingKey {
        case id, status, when, title, notes, tags, deadline, project, area, heading
        case appendNotes = "append_notes"
        case addChecklist = "add_checklist"
    }

    init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        status = try container.decodeIfPresent(String.self, forKey: .status)
        when = try container.decodeIfPresent(String.self, forKey: .when)
        title = try container.decodeIfPresent(String.self, forKey: .title)
        notes = try container.decodeIfPresent(String.self, forKey: .notes)
        appendNotes = try container.decodeIfPresent(String.self, forKey: .appendNotes)
        tags = try container.decodeIfPresent([String].self, forKey: .tags)
        deadline = try DeadlineInput.decode(container, key: .deadline)
        addChecklist = try container.decodeIfPresent([String].self, forKey: .addChecklist)
        project = try container.decodeIfPresent(String.self, forKey: .project)
        area = try container.decodeIfPresent(String.self, forKey: .area)
        heading = try container.decodeIfPresent(String.self, forKey: .heading)
    }
}
