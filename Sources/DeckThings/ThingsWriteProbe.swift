import DeckCore
import Foundation

struct ThingsWriteProbe {
    static let titlePrefix = "Deck test – safe to delete"
    static let appleScriptPrefix = "appleScript."

    let provider = ThingsTodoProvider()
    private let counter = ThingsProbeEventCounter()

    func run() async -> ThingsWriteProbeReport {
        let token = (try? await provider.authToken()) == nil ? "missing" : "database"
        var report = ThingsWriteProbeReport(health: await provider.health, tokenSource: token)
        let listener = Task { [provider, counter] in
            for await _ in provider.changes { await counter.increment() }
        }
        defer { listener.cancel() }
        try? await Task.sleep(for: .milliseconds(300))
        let started = ContinuousClock.now
        let stamp = ISO8601DateFormatter().string(from: Date())
        let title = "\(Self.titlePrefix) \(stamp)"
        var created: TodoID?
        await step("create", into: &report) {
            created = try await provider.create(TodoDraft(title: title, notes: "Created by Deck --probe things write"))
        }
        if let id = created {
            await exercise(id, title: title, into: &report)
            await step("trash", into: &report) { try await provider.apply(.trash, to: id) }
        } else {
            report.error = "create failed"
        }
        report.totalMs = Self.milliseconds(since: started)
        await runAppleScriptFallbacks(title: "\(title) AppleScript", into: &report)
        await runLibrary(title: title, into: &report)
        await cleanUp(titlePrefix: title, into: &report)
        report.testTodosOutsideTrash = try? await provider.untrashedCount(titlePrefix: Self.titlePrefix)
        return report
    }

    private func cleanUp(titlePrefix: String, into report: inout ThingsWriteProbeReport) async {
        for id in (try? await provider.untrashedIDs(titlePrefix: titlePrefix)) ?? [] {
            await step("cleanUpTrash", into: &report) { try await provider.apply(.trash, to: TodoID(id)) }
        }
    }

    private func exercise(_ id: TodoID, title: String, into report: inout ThingsWriteProbeReport) async {
        await step("readBack", into: &report) {
            let todo = try await provider.today().todos.first { $0.id == id }
            guard let todo, todo.title == title, todo.status == .open, !todo.isEvening else {
                throw ThingsError.writeNotConfirmed("read back")
            }
        }
        let mutations = await mutations(title: title)
        for (name, mutation) in mutations {
            await step(name, into: &report) { try await provider.apply(mutation, to: id) }
            if name == "appendChecklist" {
                await step("readChecklist", into: &report) {
                    let todo = try await provider.today().todos.first { $0.id == id }
                    guard todo?.checklistItems.map(\.title) == ["Deck test item one", "Deck test item two"] else {
                        throw ThingsError.writeNotConfirmed("checklist read back")
                    }
                }
            }
        }
    }

    func mutations(title: String) async -> [(String, TodoMutation)] {
        let tomorrow = Day(Date()).adding(days: 1) ?? Day(Date())
        let tag = try? await provider.firstTagTitle()
        let edit = TodoEdit(title: title + " edited", notes: "Edited by Deck", tags: tag.map { [$0] } ?? [], deadline: .set(tomorrow))
        return [
            ("editTitleNotesTagsDeadline", .edit(edit)),
            ("clearTagsAndDeadline", .edit(TodoEdit(tags: [], deadline: .clear))),
            ("editMultilineNotes", .edit(TodoEdit(notes: "Line one\n\nFrom Deck test meeting\ndeck://meeting/probe"))),
            ("appendChecklist", .edit(TodoEdit(appendChecklist: ["Deck test item one", "Deck test item two"]))),
            ("scheduleEvening", .schedule(.evening)),
            ("scheduleToday", .schedule(.today)),
            ("scheduleAnytime", .schedule(.anytime)),
            ("scheduleTodayFromAnytime", .schedule(.today)),
            ("scheduleTomorrowWithReminder", .schedule(.tomorrow, reminder: TimeOfDay(hour: 9, minute: 0))),
            ("scheduleTomorrow", .schedule(.tomorrow)),
            ("scheduleDate", .schedule(.date(tomorrow.adding(days: 2) ?? tomorrow))),
            ("scheduleSomeday", .schedule(.someday)),
            ("scheduleTodayAgain", .schedule(.today)),
            ("complete", .complete),
            ("reopen", .reopen),
            ("cancel", .cancel),
            ("reopenCanceled", .reopen),
        ]
    }

    func step(_ name: String, into report: inout ThingsWriteProbeReport, _ body: () async throws -> Void) async {
        let eventsBefore = await counter.count
        let started = ContinuousClock.now
        var failure: String?
        do {
            try await body()
        } catch {
            failure = String(describing: error)
        }
        let ms = Self.milliseconds(since: started)
        if ThingsURLOpener.isThingsActive { report.thingsCameToFront = true }
        try? await Task.sleep(for: .milliseconds(900))
        let events = await counter.count - eventsBefore
        let result = ThingsWriteProbeStep(step: name, ok: failure == nil, ms: ms, changeEvents: events, error: failure)
        if name.hasPrefix(Self.appleScriptPrefix) {
            report.appleScriptSteps.append(result)
        } else {
            report.steps.append(result)
        }
    }

    private static func milliseconds(since start: ContinuousClock.Instant) -> Int {
        let elapsed = ContinuousClock.now - start
        return Int(elapsed.components.seconds * 1000 + elapsed.components.attoseconds / 1_000_000_000_000_000)
    }
}
