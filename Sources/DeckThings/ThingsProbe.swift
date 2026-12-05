import DeckCore
import Foundation

public enum ThingsProbe {
    public static func run(_ arguments: [String]) async -> Int32 {
        let provider = ThingsTodoProvider()
        var report = ThingsProbeReport(health: await provider.health)
        do {
            report.content = try await provider.today()
        } catch {
            report.error = String(describing: error)
        }
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(report) else { return 1 }
        FileHandle.standardOutput.write(data + Data("\n".utf8))
        return report.error == nil ? 0 : 1
    }
}
