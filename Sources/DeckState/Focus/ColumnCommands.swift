import Foundation

@MainActor
public enum ColumnCommands {
    public static func make(focus: FocusModel) -> [Command] {
        [
            make("board.column.next", "Next column", .tab, hint: true) { [weak focus] in focus?.cycleColumn(by: 1) },
            make("board.column.previous", "Previous column", .tab, .shift) { [weak focus] in focus?.cycleColumn(by: -1) },
            make("board.column.right", "Column to the right", .right) { [weak focus] in focus?.stepColumn(by: 1) },
            make("board.column.left", "Column to the left", .left) { [weak focus] in focus?.stepColumn(by: -1) },
        ]
    }

    private static func make(
        _ id: CommandID,
        _ title: String,
        _ key: Key,
        _ modifiers: KeyModifiers = [],
        hint: Bool = false,
        perform: @escaping @MainActor () -> Void
    ) -> Command {
        var cmd = Command.key(id, title, key, modifiers, hint: hint, perform: perform)
        cmd.logsRun = true
        return cmd
    }
}
