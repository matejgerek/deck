import DeckCore
import Foundation

extension ThingsWriteProbe {
    func runAppleScriptFallbacks(title: String, into report: inout ThingsWriteProbeReport) async {
        let prefix = Self.appleScriptPrefix
        var created: String?
        await step(prefix + "create", into: &report) {
            created = try await provider.create(TodoDraft(title: title, notes: "Created by Deck --probe things write")).rawValue
        }
        guard let id = created else { return }
        for (name, mutation) in await mutations(title: title) + [("trash", .trash)] {
            await runScript(name, mutation, on: id, into: &report)
        }
    }

    func runLibraryScripts(title: String, project: ProjectID, area: AreaID?, into report: inout ThingsWriteProbeReport) async {
        if let twin = try? await provider.ids(titled: title + " twin").first {
            var moves: [(String, TodoMutation)] = [("moveToProject", .move(.project(project)))]
            if let area { moves.append(("moveToArea", .move(.area(area)))) }
            moves += [
                ("moveOut", .move(.noProjectOrArea)),
                ("appendNotes", .edit(TodoEdit(appendNotes: "Deck test appended by AppleScript"))),
            ]
            for (name, mutation) in moves { await runScript(name, mutation, on: twin, into: &report) }
        }
        guard let plain = try? await provider.ids(titled: title + " plain project", isProject: true).first else { return }
        let date = Day(Date()).adding(days: 4) ?? Day(Date())
        var changes: [(String, TodoMutation)] = [
            ("projectScheduleToday", .schedule(.today)),
            ("projectScheduleSomeday", .schedule(.someday)),
            ("projectEdit", .edit(TodoEdit(title: title + " plain project edited", notes: "Edited by Deck", deadline: .set(date)))),
        ]
        if let area { changes.append(("projectMoveToArea", .move(.area(area)))) }
        changes += [
            ("projectMoveOut", .move(.noProjectOrArea)),
            ("projectComplete", .complete),
            ("projectReopen", .reopen),
            ("projectCancel", .cancel),
            ("projectReopenCanceled", .reopen),
        ]
        for (name, mutation) in changes { await runScript(name, mutation, on: plain, into: &report) }
    }

    func runScript(_ name: String, _ mutation: TodoMutation, on id: String, into report: inout ThingsWriteProbeReport) async {
        let (today, tomorrow) = await provider.days()
        guard let state = try? await provider.state(of: id) else {
            await step(Self.appleScriptPrefix + name, into: &report) { throw ThingsError.todoNotFound(id) }
            return
        }
        guard let script = ThingsAppleScript.fallback(for: mutation, of: state, today: today) else { return }
        await step(Self.appleScriptPrefix + name, into: &report) {
            let expectation = ThingsExpectation(mutation: mutation, today: today, tomorrow: tomorrow, notesBefore: state.notes)
            _ = try await script.run()
            guard try await provider.confirm(id, within: .seconds(3), expectation.isMet) else {
                throw ThingsError.writeNotConfirmed(script.name)
            }
        }
    }
}
