import Foundation

struct FixtureSuggestionSpec: Sendable {
    enum Status: Sendable {
        case pending
        case approved
        case skipped
    }

    var title: String
    var owner: String
    var due: String
    var status: Status

    init(_ title: String, _ owner: String, _ due: String, _ status: Status = .pending) {
        self.title = title
        self.owner = owner
        self.due = due
        self.status = status
    }
}
