import DeckCore
import Foundation
import Observation

@MainActor
@Observable
public final class AppSettings {
    public var hotKey: HotKey {
        didSet {
            store(hotKey, for: Keys.hotKey)
            changed(Keys.hotKey, .string(hotKey.label))
        }
    }
    public var shownCalendarIDs: Set<CalendarID>? {
        didSet {
            defaults.set(shownCalendarIDs.map { $0.map(\.rawValue).sorted() }, forKey: Keys.shownCalendars)
            changed(Keys.shownCalendars, shownCalendarIDs.map { .int($0.count) } ?? "all")
        }
    }
    public var shownAreaIDs: Set<AreaID>? {
        didSet {
            defaults.set(shownAreaIDs.map { $0.map(\.rawValue).sorted() }, forKey: Keys.shownAreas)
            changed(Keys.shownAreas, shownAreaIDs.map { .int($0.count) } ?? "all")
        }
    }
    public var showsNoArea: Bool {
        didSet {
            defaults.set(showsNoArea, forKey: Keys.showsNoArea)
            changed(Keys.showsNoArea, .bool(showsNoArea))
        }
    }
    public var timeBlockCalendarID: CalendarID? {
        didSet {
            defaults.set(timeBlockCalendarID?.rawValue, forKey: Keys.timeBlockCalendar)
            changed(Keys.timeBlockCalendar, .bool(timeBlockCalendarID != nil))
        }
    }
    public var userName: String {
        didSet {
            defaults.set(userName, forKey: Keys.userName)
            if oldValue.isEmpty != userName.isEmpty { changed(Keys.userName, userName.isEmpty ? "empty" : "set") }
        }
    }
    public var appearance: Appearance {
        didSet {
            defaults.set(appearance.rawValue, forKey: Keys.appearance)
            changed(Keys.appearance, .string(appearance.rawValue))
        }
    }
    public var removeFillers: Bool {
        didSet {
            defaults.set(removeFillers, forKey: Keys.removeFillers)
            changed(Keys.removeFillers, .bool(removeFillers))
        }
    }
    public var voiceCommands: Bool {
        didSet {
            defaults.set(voiceCommands, forKey: Keys.voiceCommands)
            changed(Keys.voiceCommands, .bool(voiceCommands))
        }
    }
    public var voiceLocale: String {
        didSet {
            defaults.set(voiceLocale, forKey: Keys.voiceLocale)
            changed(Keys.voiceLocale, .string(voiceLocale))
        }
    }
    public var outsideAgents: Bool {
        didSet {
            defaults.set(outsideAgents, forKey: Keys.outsideAgents)
            changed(Keys.outsideAgents, .bool(outsideAgents))
        }
    }

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let activity: ActivityTracker

    public nonisolated static func storedShownCalendarIDs() -> Set<CalendarID>? {
        UserDefaults.standard.stringArray(forKey: Keys.shownCalendars).map { Set($0.map(CalendarID.init(rawValue:))) }
    }

    public nonisolated static func storedUserName() -> String? {
        let stored = UserDefaults.standard.string(forKey: Keys.userName)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return stored.isEmpty ? defaultUserName : stored
    }

    public nonisolated static var defaultUserName: String? {
        let name = NSFullUserName().trimmingCharacters(in: .whitespacesAndNewlines)
        return name.isEmpty ? nil : name
    }

    public nonisolated static func storedRemoveFillers() -> Bool {
        UserDefaults.standard.object(forKey: Keys.removeFillers) as? Bool ?? true
    }

    public init(defaults: UserDefaults = .standard, activity: ActivityTracker = ActivityTracker()) {
        self.defaults = defaults
        self.activity = activity
        hotKey = defaults.data(forKey: Keys.hotKey).flatMap { try? JSONDecoder().decode(HotKey.self, from: $0) } ?? .standard
        shownCalendarIDs = defaults.stringArray(forKey: Keys.shownCalendars).map { Set($0.map(CalendarID.init(rawValue:))) }
        shownAreaIDs = defaults.stringArray(forKey: Keys.shownAreas).map { Set($0.map(AreaID.init(rawValue:))) }
        showsNoArea = defaults.object(forKey: Keys.showsNoArea) as? Bool ?? true
        timeBlockCalendarID = defaults.string(forKey: Keys.timeBlockCalendar).map(CalendarID.init(rawValue:))
        userName = defaults.string(forKey: Keys.userName) ?? ""
        appearance = defaults.string(forKey: Keys.appearance).flatMap(Appearance.init(rawValue:)) ?? .system
        removeFillers = defaults.object(forKey: Keys.removeFillers) as? Bool ?? true
        voiceCommands = defaults.object(forKey: Keys.voiceCommands) as? Bool ?? true
        voiceLocale = defaults.string(forKey: Keys.voiceLocale) ?? Self.defaultVoiceLocale
        outsideAgents = defaults.object(forKey: Keys.outsideAgents) as? Bool ?? true
    }

    public static let defaultVoiceLocale = "en-US"
    public static let voiceLocales = ["en-US", "en-GB", "en-AU", "en-CA", "en-IN", "de-DE", "fr-FR", "es-ES", "it-IT", "pt-BR", "ja-JP"]

    public func isShown(_ calendar: CalendarID) -> Bool {
        shownCalendarIDs?.contains(calendar) ?? true
    }

    public func setShown(_ shown: Bool, calendar: CalendarID, among all: [CalendarID]) {
        var ids = (shownCalendarIDs ?? Set(all)).intersection(all)
        if shown {
            ids.insert(calendar)
        } else {
            ids.remove(calendar)
        }
        shownCalendarIDs = ids.isSuperset(of: all) ? nil : ids
    }

    public func isShown(area: AreaID) -> Bool {
        shownAreaIDs?.contains(area) ?? true
    }

    public func setShown(_ shown: Bool, area: AreaID, among all: [AreaID]) {
        var ids = (shownAreaIDs ?? Set(all)).intersection(all)
        if shown {
            ids.insert(area)
        } else {
            ids.remove(area)
        }
        shownAreaIDs = ids.isSuperset(of: all) ? nil : ids
    }

    private func changed(_ key: String, _ value: ActivityValue) {
        activity.log(
            "setting.changed",
            target: .setting(key),
            origin: ActivityOrigin.current ?? .user(.click),
            p: ["key": .string(key), "value": value]
        )
    }

    private func store(_ value: some Encodable, for key: String) {
        defaults.set(try? JSONEncoder().encode(value), forKey: key)
    }

    private enum Keys {
        static let hotKey = "hotKey"
        static let shownCalendars = "shownCalendars"
        static let shownAreas = "shownAreas"
        static let showsNoArea = "showsNoArea"
        static let timeBlockCalendar = "timeBlockCalendar"
        static let appearance = "appearance"
        static let userName = "userName"
        static let removeFillers = "removeFillers"
        static let voiceCommands = "voiceCommands"
        static let voiceLocale = "voiceLocale"
        static let outsideAgents = "outsideAgents"
    }
}
