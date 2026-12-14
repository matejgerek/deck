import DeckCore
import Foundation

public enum ThingsProbe {
    public static func run(_ arguments: [String]) async -> Int32 {
        if arguments.first == "write" {
            let report = await ThingsWriteProbe().run()
            return write(report) && report.ok ? 0 : 1
        }
        let provider = ThingsTodoProvider()
        var report = ThingsProbeReport(health: await provider.health)
        do {
            report.content = try await provider.openWork()
        } catch {
            report.error = String(describing: error)
        }
        let library = await ThingsProbeLibrary.collect(from: provider)
        report.library = library
        return write(report) && report.error == nil && library.errors.isEmpty ? 0 : 1
    }

    private static func write(_ report: some Encodable) -> Bool {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(report) else { return false }
        FileHandle.standardOutput.write(data + Data("\n".utf8))
        return true
    }
}
