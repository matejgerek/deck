import DeckCore
import Foundation

extension ThingsWriteProbe {
    func runAppleScriptFallbacks(title: String, into report: inout ThingsWriteProbeReport) async -> String? {
        let prefix = Self.appleScriptPrefix
        var created: String?
        await step(prefix + "create", into: &report) {
            created = try await provider.create(TodoDraft(title: title, notes: "Created by Deck --probe things write")).rawValue
        }
        guard let id = created else { return nil }
        let (today, tomorrow) = await provider.days()
        for (name, mutation) in await mutations(title: title) + [("trash", .trash)] {
            guard let script = ThingsAppleScript.fallback(for: mutation, of: id, today: today) else { continue }
            let expectation = ThingsExpectation(mutation: mutation, today: today, tomorrow: tomorrow)
            await step(prefix + name, into: &report) {
                _ = try await script.run()
                guard try await provider.confirm(id, within: .seconds(3), expectation.isMet) else {
                    throw ThingsError.writeNotConfirmed(script.name)
                }
            }
        }
        return id
    }
}
