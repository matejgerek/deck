import Foundation

struct ProcessResult: Sendable {
    var status: Int32
    var output: Data
    var error: Data
}
