import Foundation

@MainActor
public struct Command: Identifiable {
    public let id: CommandID
    private let makeTitle: @MainActor () -> String
    public var shortcut: KeyShortcut?
    public var layer: FocusLayer
    public var area: FocusArea?
    public var showsInHints: Bool
    public var hintKey: String?
    public var hintTitle: String?
    public var liveHintKey: (@MainActor () -> String)?
    public var liveHintTitle: (@MainActor () -> String)?
    public var logsRun: Bool
    public var isAvailable: @MainActor () -> Bool
    public var perform: @MainActor () -> Void

    public init(
        id: CommandID,
        title: @escaping @autoclosure @MainActor () -> String,
        shortcut: KeyShortcut? = nil,
        layer: FocusLayer = .board,
        area: FocusArea? = nil,
        showsInHints: Bool = false,
        hintKey: String? = nil,
        hintTitle: String? = nil,
        liveHintKey: (@MainActor () -> String)? = nil,
        liveHintTitle: (@MainActor () -> String)? = nil,
        logsRun: Bool = false,
        isAvailable: @escaping @MainActor () -> Bool = { true },
        perform: @escaping @MainActor () -> Void
    ) {
        self.id = id
        makeTitle = title
        self.shortcut = shortcut
        self.layer = layer
        self.area = area
        self.showsInHints = showsInHints
        self.hintKey = hintKey
        self.hintTitle = hintTitle
        self.liveHintKey = liveHintKey
        self.liveHintTitle = liveHintTitle
        self.logsRun = logsRun
        self.isAvailable = isAvailable
        self.perform = perform
    }

    public var title: String { makeTitle() }

    public var keyLabel: String? { liveHintKey?() ?? hintKey ?? shortcut?.label }

    public var hintText: String { liveHintTitle?() ?? hintTitle ?? title }

    public static func key(
        _ id: CommandID,
        _ title: @escaping @autoclosure @MainActor () -> String,
        _ key: Key? = nil,
        _ modifiers: KeyModifiers = [],
        layer: FocusLayer = .board,
        area: FocusArea? = nil,
        hint: Bool = false,
        when available: @escaping @MainActor () -> Bool = { true },
        perform: @escaping @MainActor () -> Void
    ) -> Command {
        Command(
            id: id, title: title(), shortcut: key.map { KeyShortcut($0, modifiers: modifiers) },
            layer: layer, area: area, showsInHints: hint, isAvailable: available, perform: perform
        )
    }
}
