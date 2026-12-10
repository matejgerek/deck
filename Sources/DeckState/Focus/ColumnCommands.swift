import Foundation

@MainActor
public enum ColumnCommands {
    public static func make(focus: FocusModel) -> [Command] {
        [
            Command(
                id: CommandID("board.column.next"),
                title: "Next column",
                shortcut: KeyShortcut(.tab),
                showsInHints: true,
                perform: { [weak focus] in focus?.cycleColumn(by: 1) }
            ),
            Command(
                id: CommandID("board.column.previous"),
                title: "Previous column",
                shortcut: KeyShortcut(.tab, modifiers: .shift),
                perform: { [weak focus] in focus?.cycleColumn(by: -1) }
            ),
            Command(
                id: CommandID("board.column.right"),
                title: "Column to the right",
                shortcut: KeyShortcut(.right),
                perform: { [weak focus] in focus?.stepColumn(by: 1) }
            ),
            Command(
                id: CommandID("board.column.left"),
                title: "Column to the left",
                shortcut: KeyShortcut(.left),
                perform: { [weak focus] in focus?.stepColumn(by: -1) }
            ),
        ]
    }
}
