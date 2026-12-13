import Foundation

struct NewProjectInput: Decodable {
    var title: String
    var area: String?
    var when: String?
    var deadline: String?
    var notes: String?
    var headings: [String]?
}
