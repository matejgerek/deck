import Foundation

struct ThingsWriteProbeStep: Encodable {
    var step: String
    var ok: Bool
    var ms: Int
    var changeEvents: Int
    var error: String?
}
