import DeckCore
import Foundation

struct ThingsProbeReport: Encodable {
    var health: Health
    var content: TodaySnapshot?
    var library: ThingsProbeLibrary?
    var error: String?
}
