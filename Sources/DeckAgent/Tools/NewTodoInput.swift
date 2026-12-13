import Foundation

struct NewTodoInput: Decodable {
    var title: String
    var notes: String?
    var when: String?
    var deadline: String?
    var tags: [String]?
    var checklist: [String]?
    var project: String?
    var area: String?
    var heading: String?
    var fromMeeting: String?

    private enum CodingKeys: String, CodingKey {
        case title, notes, when, deadline, tags, checklist, project, area, heading
        case fromMeeting = "from_meeting"
    }
}
