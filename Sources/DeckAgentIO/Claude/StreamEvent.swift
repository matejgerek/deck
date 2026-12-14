import Foundation

struct StreamEvent: Decodable {
    struct Delta: Decodable {
        var stopReason: String?

        enum CodingKeys: String, CodingKey {
            case stopReason = "stop_reason"
        }
    }

    var type: String
    var delta: Delta?
}
