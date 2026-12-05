import DeckCore
import Foundation

struct ThingsProbeReport: Encodable {
    var health: Health
    var content: TodaySnapshot?
    var error: String?
}
