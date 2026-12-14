import DeckFixtures
import Foundation

struct LaunchOptions {
    var probe: ProbeKind?
    var probeArguments: [String] = []
    var fixtures: FixtureScenario?
    var unknownFixtures: String?
    var snapshot: String?
    var liveAgent = false
    var mcp = false

    init(arguments: [String]) {
        let values = Array(arguments.dropFirst())
        for (index, argument) in values.enumerated() {
            let next = index + 1 < values.count ? values[index + 1] : nil
            switch argument {
            case "--probe":
                probe = next.flatMap(ProbeKind.init(rawValue:))
                probeArguments = Array(values.dropFirst(index + 2))
            case "--fixtures":
                fixtures = next.flatMap(FixtureScenario.init(rawValue:))
                if fixtures == nil { unknownFixtures = next ?? "" }
            case "--snapshot":
                snapshot = next
            case "--live-agent":
                liveAgent = true
            case "--mcp":
                mcp = true
            default:
                continue
            }
        }
    }
}
