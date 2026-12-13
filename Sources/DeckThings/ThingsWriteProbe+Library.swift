import DeckCore
import Foundation

extension ThingsWriteProbe {
    func runLibrary(title: String, into report: inout ThingsWriteProbeReport) async {
        let area = try? await provider.places().areas.first?.id
        let today = Day(Date())
        var project: ProjectID?
        var headings: [HeadingID] = []
        await step("createProjectWithHeadings", into: &report) {
            let deadline = today.adding(days: 5)
            let draft = ProjectDraft(
                title: title + " project",
                notes: "Created by Deck --probe things write",
                area: area,
                when: .someday,
                deadline: deadline,
                headings: ["Deck test heading one", "Deck test heading two"]
            )
            let id = try await provider.createProject(draft)
            project = id
            let found = try await provider.places().project(id)
            guard let found, found.headings.count == 2, found.areaID == area, found.deadline == deadline,
                  found.when == .someday, found.notes == draft.notes else {
                throw ThingsError.writeNotConfirmed("project read back")
            }
            headings = found.headings.map(\.id)
        }
        await step("createPlainProject", into: &report) {
            let id = try await provider.createProject(ProjectDraft(title: title + " plain project", when: .today))
            let found = try await provider.places().projectsWithoutArea.first { $0.id == id }
            guard found?.when == .today else { throw ThingsError.writeNotConfirmed("plain project read back") }
        }
        guard let project, headings.count == 2 else { return }
        let placed = await createPlaced(title: title, project: project, heading: headings[0], into: &report)
        await createTwins(title: title, into: &report)
        guard let placed else { return }
        var moves: [(String, TodoPlace)] = [
            ("moveToProject", .project(project)),
            ("moveToHeadingTwo", .project(project, heading: headings[1])),
        ]
        if let area { moves.append(("moveToArea", .area(area))) }
        moves += [("moveOut", .noProjectOrArea), ("moveBackToHeading", .project(project, heading: headings[0]))]
        for (name, place) in moves {
            await step(name, into: &report) {
                try await provider.apply(.move(place), to: placed)
                guard try await read(placed)?.place == place else { throw ThingsError.writeNotConfirmed("\(name) read back") }
            }
        }
        await step("appendNotes", into: &report) {
            try await provider.apply(.edit(TodoEdit(appendNotes: "Deck test appended line")), to: placed)
            guard try await read(placed)?.notes.hasSuffix("Deck test appended line") == true else {
                throw ThingsError.writeNotConfirmed("append notes read back")
            }
        }
        await checkLists(placed, project: project, title: title, into: &report)
        await changeProject(project, area: area, title: title, into: &report)
        await runLibraryScripts(title: title, project: project, area: area, into: &report)
    }

    private func createPlaced(title: String, project: ProjectID, heading: HeadingID, into report: inout ThingsWriteProbeReport) async
        -> TodoID? {
        var placed: TodoID?
        await step("createInHeadingWithChecklist", into: &report) {
            let checklist = ["Deck test item one", "Deck test item two"]
            let draft = TodoDraft(title: title + " placed", place: .project(project, heading: heading), checklist: checklist)
            let id = try await provider.create(draft)
            placed = id
            let todo = try await read(id)
            guard todo?.projectID == project, todo?.headingID == heading, todo?.checklistItems.map(\.title) == checklist else {
                throw ThingsError.writeNotConfirmed("placed create read back")
            }
        }
        return placed
    }

    private func createTwins(title: String, into report: inout ThingsWriteProbeReport) async {
        await step("createSameTitleTwice", into: &report) {
            let draft = TodoDraft(title: title + " twin", when: .someday)
            async let first = provider.create(draft)
            async let second = provider.create(draft)
            let ids = try await [first, second]
            guard ids[0] != ids[1] else { throw ThingsError.writeNotConfirmed("two distinct ids") }
            let someday = try await provider.todos(matching: TodoQuery(list: .someday)).map(\.id)
            guard ids.allSatisfy(someday.contains) else { throw ThingsError.writeNotConfirmed("twins in Someday") }
        }
    }

    private func checkLists(_ todo: TodoID, project: ProjectID, title: String, into report: inout ThingsWriteProbeReport) async {
        await step("listTodayByProject", into: &report) {
            let ids = try await provider.todos(matching: TodoQuery(list: .today, project: project)).map(\.id)
            guard ids.contains(todo) else { throw ThingsError.writeNotConfirmed("today by project") }
        }
        await step("searchTitle", into: &report) {
            let ids = try await provider.todos(matching: TodoQuery(search: title + " placed")).map(\.id)
            guard ids == [todo] else { throw ThingsError.writeNotConfirmed("search") }
        }
        await step("listUpcoming", into: &report) {
            let day = Day(Date()).adding(days: 2) ?? Day(Date())
            try await provider.apply(.schedule(.date(day)), to: todo)
            let found = try await provider.todos(matching: TodoQuery(list: .upcoming, days: 7)).first { $0.id == todo }
            guard found?.when == .date(day) else { throw ThingsError.writeNotConfirmed("upcoming") }
        }
        await step("completeProjectWithOpenTodoRefused", into: &report) {
            do {
                try await provider.apply(.complete, to: project)
            } catch ThingsError.projectHasOpenTodos(1) {
                return
            }
            throw ThingsError.writeNotConfirmed("refusal")
        }
        await step("listLogbook", into: &report) {
            try await provider.apply(.complete, to: todo)
            let ids = try await provider.todos(matching: TodoQuery(list: .logbook)).map(\.id)
            guard ids.first == todo else { throw ThingsError.writeNotConfirmed("logbook newest first") }
        }
    }

    private func changeProject(_ project: ProjectID, area: AreaID?, title: String, into report: inout ThingsWriteProbeReport) async {
        let today = Day(Date())
        let date = today.adding(days: 3) ?? today
        var changes: [(String, ProjectMutation)] = [
            ("projectScheduleToday", .schedule(.today)),
            ("projectScheduleEvening", .schedule(.evening)),
            ("projectScheduleDate", .schedule(.date(date))),
            ("projectScheduleSomeday", .schedule(.someday)),
            ("projectEdit", .edit(ProjectEdit(title: title + " project edited", notes: "Edited by Deck", deadline: .set(date)))),
            ("projectClearDeadline", .edit(ProjectEdit(deadline: .clear))),
            ("projectMoveOutOfArea", .move(toArea: nil)),
        ]
        if let area { changes.append(("projectMoveToArea", .move(toArea: area))) }
        changes += [
            ("projectComplete", .complete),
            ("projectReopen", .reopen),
            ("projectCancel", .cancel),
            ("projectReopenCanceled", .reopen),
        ]
        for (name, change) in changes {
            await step(name, into: &report) { try await provider.apply(change, to: project) }
            if name == "projectScheduleDate" {
                await step("projectInUpcoming", into: &report) {
                    let ids = try await provider.todos(matching: TodoQuery(list: .upcoming)).map(\.id)
                    guard ids.contains(TodoID(project.rawValue)) else { throw ThingsError.writeNotConfirmed("project upcoming") }
                }
            }
        }
    }

    private func read(_ id: TodoID) async throws -> Todo? {
        try await provider.todos(matching: TodoQuery(ids: [id])).first
    }
}
