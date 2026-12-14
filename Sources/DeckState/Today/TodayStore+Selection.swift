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
        let cursors = cachedCursors
        guard !cursors.isEmpty else { return }
        let index = cursor.flatMap { cachedCursorIndex[$0] } ?? 0
        place(cursors[max(0, min(cursors.count - 1, index + offset))])
    }

    func keepPosition(of id: TodoID, while change: () -> Void) {
        guard cursor == .todo(id), let index = cachedCursorIndex[.todo(id)] else {
            change()
            return
        }
        change()
        let after = cachedCursors
        guard !after.isEmpty else { return }
        place(after[min(index, after.count - 1)])
    }

    var cursor: TodayCursor? {
        guard !cachedCursors.isEmpty else { return nil }
        if picksDoneRow, cachedCursorIndex[.doneRow] != nil { return .doneRow }
        if picksOlderRow, cachedCursorIndex[.olderRow] != nil { return .olderRow }
        if let selectedID, cachedCursorIndex[.todo(selectedID)] != nil { return .todo(selectedID) }
        return cachedCursors.first
    }

    func rebuildCursorCache() {
        guard let list = currentList else {
            cachedCursors = []
            cachedCursorIndex = [:]
            return
        }
        var result = list.now.map { TodayCursor.todo($0.id) }
        result += list.groups.flatMap(\.items).map { .todo($0.id) }
        if !list.older.isEmpty {
            result.append(.olderRow)
            if showsOlder { result += list.older.map { .todo($0.id) } }
        }
        if !list.done.isEmpty {
            result.append(.doneRow)
            if showsDone { result += list.done.map { .todo($0.id) } }
        }
        var index: [TodayCursor: Int] = Dictionary(minimumCapacity: result.count)
        for (pos, entry) in result.enumerated() where index[entry] == nil {
            index[entry] = pos
        }
        cachedCursors = result
        cachedCursorIndex = index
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
