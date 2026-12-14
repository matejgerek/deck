import DeckCore
import Foundation

extension Todo {
    func with(id: TodoID) -> Todo {
        Todo(
            id: id, title: title, notes: notes, kind: kind, status: status, isEvening: isEvening, project: project,
            projectID: projectID, area: area, areaID: areaID, tags: tags, deadline: deadline, reminder: reminder,
            checklist: checklist, checklistItems: checklistItems, heading: heading, headingID: headingID, when: when,
            scheduledDay: scheduledDay, repeats: repeats, created: created, modified: modified
        )
    }
}
