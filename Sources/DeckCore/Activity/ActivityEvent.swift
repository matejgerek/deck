import Foundation

public struct ActivityEvent: Hashable, Sendable, Codable {
    public static let schemaVersion = 1

    public var version: Int
    public var time: Date
    public var utcOffsetMinutes: Int
    public var day: Day
    public var sequence: Int
    public var session: String?
    public var run: AgentRunID?
    public var name: String
    public var actor: ActivityActor
    public var source: ActivitySource
    public var command: String?
    public var focusArea: String?
    public var focusLayer: String?
    public var target: ActivityTarget?
    public var outcome: ActivityOutcome?
    public var milliseconds: Int?
    public var correlation: String?
    public var properties: [String: ActivityValue]
    public var appVersion: String
    public var build: String
    public var flavor: String

    public init(
        name: String,
        actor: ActivityActor,
        source: ActivitySource,
        time: Date = Date(),
        calendar: Calendar = .current,
        sequence: Int,
        session: String? = nil,
        run: AgentRunID? = nil,
        command: String? = nil,
        focusArea: String? = nil,
        focusLayer: String? = nil,
        target: ActivityTarget? = nil,
        outcome: ActivityOutcome? = nil,
        milliseconds: Int? = nil,
        correlation: String? = nil,
        properties: [String: ActivityValue] = [:],
        appVersion: String,
        build: String,
        flavor: String
    ) {
        version = Self.schemaVersion
        self.time = time
        utcOffsetMinutes = calendar.timeZone.secondsFromGMT(for: time) / 60
        day = Day(time, calendar: calendar)
        self.sequence = sequence
        self.session = session
        self.run = run
        self.name = name
        self.actor = actor
        self.source = source
        self.command = command
        self.focusArea = focusArea
        self.focusLayer = focusLayer
        self.target = target
        self.outcome = outcome
        self.milliseconds = milliseconds
        self.correlation = correlation
        self.properties = properties
        self.appVersion = appVersion
        self.build = build
        self.flavor = flavor
    }

    private enum CodingKeys: String, CodingKey {
        case version = "v"
        case time = "ts"
        case utcOffsetMinutes = "tz"
        case day
        case sequence = "seq"
        case session = "sid"
        case run
        case name
        case actor
        case source = "src"
        case command = "cmd"
        case focusArea = "area"
        case focusLayer = "layer"
        case target
        case outcome
        case milliseconds = "ms"
        case correlation = "corr"
        case properties = "p"
        case appVersion = "ver"
        case build
        case flavor
    }

    private static let timeStyle = Date.ISO8601FormatStyle(includingFractionalSeconds: true)

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        version = try container.decode(Int.self, forKey: .version)
        time = try Self.timeStyle.parse(container.decode(String.self, forKey: .time))
        utcOffsetMinutes = try container.decode(Int.self, forKey: .utcOffsetMinutes)
        let dayText = try container.decode(String.self, forKey: .day)
        guard let day = Day(isoDate: dayText) else {
            throw DecodingError.dataCorruptedError(forKey: .day, in: container, debugDescription: "Expected YYYY-MM-DD")
        }
        self.day = day
        sequence = try container.decode(Int.self, forKey: .sequence)
        session = try container.decodeIfPresent(String.self, forKey: .session)
        run = try container.decodeIfPresent(AgentRunID.self, forKey: .run)
        name = try container.decode(String.self, forKey: .name)
        actor = try container.decode(ActivityActor.self, forKey: .actor)
        source = try container.decode(ActivitySource.self, forKey: .source)
        command = try container.decodeIfPresent(String.self, forKey: .command)
        focusArea = try container.decodeIfPresent(String.self, forKey: .focusArea)
        focusLayer = try container.decodeIfPresent(String.self, forKey: .focusLayer)
        target = try container.decodeIfPresent(ActivityTarget.self, forKey: .target)
        outcome = try container.decodeIfPresent(ActivityOutcome.self, forKey: .outcome)
        milliseconds = try container.decodeIfPresent(Int.self, forKey: .milliseconds)
        correlation = try container.decodeIfPresent(String.self, forKey: .correlation)
        properties = try container.decodeIfPresent([String: ActivityValue].self, forKey: .properties) ?? [:]
        appVersion = try container.decode(String.self, forKey: .appVersion)
        build = try container.decode(String.self, forKey: .build)
        flavor = try container.decode(String.self, forKey: .flavor)
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(version, forKey: .version)
        try container.encode(time.formatted(Self.timeStyle), forKey: .time)
        try container.encode(utcOffsetMinutes, forKey: .utcOffsetMinutes)
        try container.encode(day.description, forKey: .day)
        try container.encode(sequence, forKey: .sequence)
        try container.encodeIfPresent(session, forKey: .session)
        try container.encodeIfPresent(run, forKey: .run)
        try container.encode(name, forKey: .name)
        try container.encode(actor, forKey: .actor)
        try container.encode(source, forKey: .source)
        try container.encodeIfPresent(command, forKey: .command)
        try container.encodeIfPresent(focusArea, forKey: .focusArea)
        try container.encodeIfPresent(focusLayer, forKey: .focusLayer)
        try container.encodeIfPresent(target, forKey: .target)
        try container.encodeIfPresent(outcome, forKey: .outcome)
        try container.encodeIfPresent(milliseconds, forKey: .milliseconds)
        try container.encodeIfPresent(correlation, forKey: .correlation)
        try container.encode(properties, forKey: .properties)
        try container.encode(appVersion, forKey: .appVersion)
        try container.encode(build, forKey: .build)
        try container.encode(flavor, forKey: .flavor)
    }
}
