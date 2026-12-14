import Foundation

extension MeetingsCommandSet {
    func deleteCommands() -> [Command] {
        [
            .key("panel.discard", "Delete meeting…", .delete, .command, layer: .meeting,
                 when: { [weak self] in self?.panel.canDiscard ?? false }, perform: { [weak self] in self?.panel.requestDelete() }),
            .key("panel.delete.confirm", "Delete", .enter, layer: .meetingDelete, hint: true) { [weak self] in
                self?.panel.confirmDelete()
            },
            .key("panel.delete.cancel", "Cancel", .escape, layer: .meetingDelete, hint: true) { [weak self] in
                self?.panel.cancelDelete()
            },
        ]
    }
}
