import DeckCore
import Foundation

extension TodayStore {
    public var selection: TodoID? {
        guard case let .todo(id)? = cursor else { return nil }
        return id
    }

    public var isDoneRowSelected: Bool { cursor == .doneRow }
    public var isOlderRowSelected: Bool { cursor == .olderRow }

    public var selectedItem: TodayItem? {
        selection.flatMap { currentList?.item($0) }
    }

    public var focusedTodoTitle: String? {
        guard isFocused, let item = selectedItem else { return nil }
        return item.todo.title
    }

    public func select(_ id: TodoID) {
        if currentList?.done.contains(where: { $0.id == id }) == true {
            showsDone = true
        }
        if currentList?.older.contains(where: { $0.id == id }) == true {
            showsOlder = true
        }
        place(.todo(id))
        focus.area = .today
    }

    public func selectDoneRow() {
        place(.doneRow)
        focus.area = .today
    }

    public func selectOlderRow() {
        place(.olderRow)
        focus.area = .today
    }

    public func toggleOlder() {
        if showsOlder, let id = selection, currentList?.older.contains(where: { $0.id == id }) == true {
            place(.olderRow)
        }
        showsOlder.toggle()
    }

    public func toggleDone() {
        if showsDone, let id = selection, currentList?.done.contains(where: { $0.id == id }) == true {
            place(.doneRow)
        }
        showsDone.toggle()
    }

    public func move(by offset: Int) {
        let cursors = cursors
        guard !cursors.isEmpty else { return }
        let index = cursor.flatMap { cursors.firstIndex(of: $0) } ?? 0
        place(cursors[max(0, min(cursors.count - 1, index + offset))])
    }

    func keepPosition(of id: TodoID, while change: () -> Void) {
        let before = cursors
        guard cursor == .todo(id), let index = before.firstIndex(of: .todo(id)) else {
            change()
            return
        }
        change()
        let after = cursors
        guard !after.isEmpty else { return }
        place(after[min(index, after.count - 1)])
    }

    var cursor: TodayCursor? {
        let cursors = cursors
        guard !cursors.isEmpty else { return nil }
        if picksDoneRow, cursors.contains(.doneRow) { return .doneRow }
        if picksOlderRow, cursors.contains(.olderRow) { return .olderRow }
        if let selectedID, cursors.contains(.todo(selectedID)) { return .todo(selectedID) }
        return cursors.first
    }

    private var cursors: [TodayCursor] {
        guard let list = currentList else { return [] }
        var result = (list.now + list.groups.flatMap(\.items)).map { TodayCursor.todo($0.id) }
        if !list.older.isEmpty {
            result.append(.olderRow)
            if showsOlder { result += list.older.map { .todo($0.id) } }
        }
        guard !list.done.isEmpty else { return result }
        result.append(.doneRow)
        if showsDone {
            result += list.done.map { .todo($0.id) }
        }
        return result
    }

    private func place(_ cursor: TodayCursor) {
        switch cursor {
        case let .todo(id):
            selectedID = id
            picksDoneRow = false
            picksOlderRow = false
        case .olderRow:
            picksOlderRow = true
            picksDoneRow = false
        case .doneRow:
            picksDoneRow = true
            picksOlderRow = false
        }
    }
}
