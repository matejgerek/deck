import DeckCore
import Foundation
import Observation

@MainActor
@Observable
public final class PlacePickerStore {
    public private(set) var state: CardState<Places> = .empty(reason: "")
    public var query = "" {
        didSet { selection = 0 }
    }
    public private(set) var selection = 0
    public private(set) var request: PlaceRequest?
    public private(set) var recent: [TodoPlace] = []

    private let library: any TodoLibrary
    private let focus: FocusModel
    private let recents: PlaceRecents
    private let timeout: Duration
    private let recentLimit = 3

    public init(library: any TodoLibrary, focus: FocusModel, recents: PlaceRecents = .none, timeout: Duration = .seconds(5)) {
        self.library = library
        self.focus = focus
        self.recents = recents
        self.timeout = timeout
        recent = recents.load().compactMap(TodoPlace.init(key:))
        focus.onDismiss { [weak self] in self?.cancel() }
    }

    public var isOpen: Bool {
        request != nil && focus.layers.contains(.placePicker)
    }

    public var places: Places? {
        switch state {
        case let .content(places), let .degraded(places, _): places
        case .empty, .unavailable: nil
        }
    }

    public var problem: String? {
        switch state {
        case let .degraded(_, reason), let .unavailable(reason, _): reason
        case let .empty(reason): reason.isEmpty ? nil : reason
        case .content: nil
        }
    }

    public func start() {
        Task { [weak self] in await self?.refresh() }
    }

    public func refresh() async {
        let library = library
        do {
            let places = try await Deadline.run(within: timeout) { try await library.places() }
            state = places.areas.isEmpty && places.projectsWithoutArea.isEmpty
                ? .empty(reason: "No projects or areas in Things yet")
                : .content(places)
        } catch {
            StateLog.state.error("Projects and areas didn't load: \(String(describing: error), privacy: .public)")
            let reason = error is TimeoutError ? "Things took too long to list projects" : "Couldn't read projects and areas from Things"
            if let places {
                state = .degraded(places, reason: reason)
            } else {
                state = .unavailable(reason: reason, fix: nil)
            }
        }
    }

    public func open(
        _ header: String,
        action: String,
        current: TodoPlace?,
        filter: String = "",
        onPick: @escaping @MainActor (PlaceChoice) -> Void,
        onCancel: @escaping @MainActor () -> Void = {}
    ) {
        guard request == nil else { return }
        request = PlaceRequest(header: header, action: action, current: current, onPick: onPick, onCancel: onCancel)
        query = filter
        focus.push(.placePicker)
        start()
    }

    public var sections: [PlaceSection] {
        let words = query.lowercased().split(whereSeparator: \.isWhitespace).map(String.init)
        let current = request?.current?.ignoringHeading
        func option(_ section: String, _ choice: PlaceChoice, indented: Bool = false, note: String? = nil) -> PlaceOption? {
            let haystack = choice.title.lowercased()
            guard words.allSatisfy(haystack.contains) else { return nil }
            return PlaceOption(
                id: "\(section)|\(choice.place.key ?? "none")",
                choice: choice,
                isIndented: indented,
                note: note,
                isCurrent: choice.place == current
            )
        }
        var sections: [PlaceSection] = []
        if let places {
            if words.isEmpty {
                let recent = recent.compactMap { choice(for: $0) }.compactMap { option("recent", $0, note: $0.area) }
                sections.append(PlaceSection(id: "recent", title: "Recent", options: recent))
            }
            for area in places.areas {
                let areaChoice = PlaceChoice(place: .area(area.id), title: area.title)
                let projects = area.projects.map { PlaceChoice(place: .project($0.id), title: $0.title, area: area.title) }
                let options = [option(area.id.rawValue, areaChoice)] + projects.map { option(area.id.rawValue, $0, indented: true) }
                sections.append(PlaceSection(id: "area|\(area.id.rawValue)", title: area.title, options: options.compactMap(\.self)))
            }
            let loose = places.projectsWithoutArea.compactMap { option("loose", PlaceChoice(place: .project($0.id), title: $0.title)) }
            sections.append(PlaceSection(id: "loose", title: "Other projects", options: loose))
        }
        let none = option("none", .none).map { [$0] } ?? []
        sections.append(PlaceSection(id: "none", title: nil, options: none))
        return sections.filter { !$0.options.isEmpty }
    }

    public var options: [PlaceOption] {
        sections.flatMap(\.options)
    }

    public var selectedOption: PlaceOption? {
        let options = options
        guard !options.isEmpty else { return nil }
        return options[min(selection, options.count - 1)]
    }

    public func move(by offset: Int) {
        let count = options.count
        guard count > 0 else { return }
        selection = (min(selection, count - 1) + offset + count) % count
    }

    public func pick() {
        guard let option = selectedOption else { return }
        pick(option)
    }

    public func pick(_ option: PlaceOption) {
        guard let request else { return }
        close(cancelled: false)
        remember(option.choice.place)
        request.onPick(option.choice)
    }

    public func cancel() {
        guard let request else { return }
        close(cancelled: true)
        request.onCancel()
    }

    public func choice(for place: TodoPlace) -> PlaceChoice? {
        switch place {
        case .noProjectOrArea:
            return PlaceChoice.none
        case let .area(id):
            return places?.area(id).map { PlaceChoice(place: .area(id), title: $0.title) }
        case let .project(id, _):
            guard let places, let project = places.project(id) else { return nil }
            let area = project.areaID.flatMap { places.area($0)?.title }
            return PlaceChoice(place: .project(id), title: project.title, area: area)
        }
    }

    public func choice(for todo: Todo) -> PlaceChoice {
        choice(for: todo.place.ignoringHeading) ?? .fallback(for: todo)
    }

    private func close(cancelled: Bool) {
        request = nil
        query = ""
        focus.remove(.placePicker, cancelled: cancelled)
    }

    private func remember(_ place: TodoPlace) {
        let place = place.ignoringHeading
        guard place != .noProjectOrArea else { return }
        recent = Array(([place] + recent.filter { $0 != place }).prefix(recentLimit))
        recents.save(recent.compactMap(\.key))
    }
}
