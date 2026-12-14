import Foundation

struct StreamBlock: Decodable {
    struct Input: Decodable {
        var done: String?
    }

    var type: String
    var id: String?
    var input: Input?
    var toolUseID: String?
    var isError: Bool?

    enum CodingKeys: String, CodingKey {
        case type
        case id
        case input
        case toolUseID = "tool_use_id"
        case isError = "is_error"
    }
}
