import DeckCore
import Foundation

struct ThingsWriteProbeReport: Encodable {
    var health: Health
    var tokenSource: String
    var steps: [ThingsWriteProbeStep] = []
    var appleScriptSteps: [ThingsWriteProbeStep] = []
    var totalMs = 0
    var thingsCameToFront = false
    var testTodosOutsideTrash: Int?
    var error: String?

    var ok: Bool { error == nil && !steps.isEmpty && (steps + appleScriptSteps).allSatisfy(\.ok) && testTodosOutsideTrash == 0 }
}
