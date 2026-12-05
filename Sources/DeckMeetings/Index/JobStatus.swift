import Foundation

enum JobStatus: String, Hashable, Sendable {
    case pending
    case running
    case failed
    case done
}
