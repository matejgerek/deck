import DeckCore
import Foundation

@MainActor
final class AgentIDs {
    private var codes: [AgentIDKind: [String: String]] = [:]
    private var raws: [AgentIDKind: [String: String]] = [:]
    private var shared: [AgentIDKind: Set<String>] = [:]

    func code(_ kind: AgentIDKind, _ raw: String) -> String {
        if let known = codes[kind]?[raw] { return known }
        let code = ShortCode.make(kind, raw)
        codes[kind, default: [:]][raw] = code
        if let other = raws[kind]?[code], other != raw {
            AgentLog.logger.fault("Two \(kind.rawValue, privacy: .public) ids share the short code \(code, privacy: .public)")
            shared[kind, default: []].insert(code)
        } else {
            raws[kind, default: [:]][code] = raw
        }
        return code
    }

    func text(_ kind: AgentIDKind, _ raw: String) -> String {
        "\(kind.rawValue):\(code(kind, raw))"
    }

    func bind(_ kind: AgentIDKind, raw: String, to code: String) {
        codes[kind, default: [:]][raw] = code
        registerRaw(kind, raw: raw, code: code)
        let canonical = ShortCode.make(kind, raw)
        if canonical != code { registerRaw(kind, raw: raw, code: canonical) }
    }

    private func registerRaw(_ kind: AgentIDKind, raw: String, code: String) {
        if let other = raws[kind]?[code], other != raw {
            shared[kind, default: []].insert(code)
        } else {
            raws[kind, default: [:]][code] = raw
        }
    }

    func raw(_ kind: AgentIDKind, code: String) -> String? {
        raws[kind]?[code]
    }

    func isShared(_ kind: AgentIDKind, code: String) -> Bool {
        shared[kind]?.contains(code) ?? false
    }

    func todo(_ id: TodoID) -> String { text(.todo, id.rawValue) }
    func project(_ id: ProjectID) -> String { text(.project, id.rawValue) }
    func area(_ id: AreaID) -> String { text(.area, id.rawValue) }
    func heading(_ id: HeadingID) -> String { text(.heading, id.rawValue) }
    func event(_ id: EventID) -> String { text(.event, id.rawValue) }
    func meeting(_ id: MeetingID) -> String { text(.meeting, id.rawValue) }

    func suggestion(_ index: Int, of meeting: MeetingID) -> String {
        "suggestion:\(code(.meeting, meeting.rawValue)).\(index + 1)"
    }

    func target(_ target: ActivityTarget) -> String? {
        switch target.type {
        case .todo: text(.todo, target.id)
        case .project: text(.project, target.id)
        case .area: text(.area, target.id)
        case .heading: text(.heading, target.id)
        case .event: text(.event, target.id)
        case .meeting: text(.meeting, target.id)
        case .suggestion:
            target.id.split(separator: "#").last.flatMap { Int($0) }.map { index in
                suggestion(index, of: MeetingID(String(target.id.prefix { $0 != "#" })))
            }
        case .gap, .setting: nil
        }
    }
}
