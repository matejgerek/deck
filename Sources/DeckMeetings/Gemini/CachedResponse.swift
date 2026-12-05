import Foundation

struct CachedResponse: Codable, Hashable, Sendable {
    var model: String
    var settings: String
    var audioSeconds: Double
    var requestSeconds: Double
    var created: Date
    var body: String
}
