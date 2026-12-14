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
        guard !cursors.order.isEmpty else { return }
        let index = cursor.flatMap { cursors.position[$0] } ?? 0
        place(cursors.order[max(0, min(cursors.order.count - 1, index + offset))])
    }

    func keepPosition(of id: TodoID, while change: () -> Void) {
        guard cursor == .todo(id), let index = cursors.position[.todo(id)] else {
            change()
            return
        }
        change()
        let after = cursors.order
        guard !after.isEmpty else { return }
        place(after[min(index, after.count - 1)])
    }

    var cursor: TodayCursor? {
        let cursors = cursors
        guard let first = cursors.order.first else { return nil }
        if picksDoneRow, cursors.position[.doneRow] != nil { return .doneRow }
        if picksOlderRow, cursors.position[.olderRow] != nil { return .olderRow }
        if let selectedID, cursors.position[.todo(selectedID)] != nil { return .todo(selectedID) }
        return first
    }

    // Every arrow key reads the cursor order dozens of times (commands, hints, rows), so build it once per list.
    private var cursors: TodayCursors {
        let list = currentList
        let showsOlder = showsOlder
        let showsDone = showsDone
        if let cached = cursorCache, cached.showsOlder == showsOlder, cached.showsDone == showsDone {
            return cached
        }
        let built = TodayCursors(
            order: Self.cursorOrder(list, showsOlder: showsOlder, showsDone: showsDone),
            showsOlder: showsOlder,
            showsDone: showsDone
        )
        cursorCache = built
        return built
    }

    private static func cursorOrder(_ list: TodayList?, showsOlder: Bool, showsDone: Bool) -> [TodayCursor] {
        guard let list else { return [] }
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
