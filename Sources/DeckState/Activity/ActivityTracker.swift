import DeckCore
import Foundation

@MainActor
public final class ActivityTracker {
    public internal(set) var session: String?
    let recorder: any ActivityRecorder
    weak var focus: FocusModel?
    let now: @Sendable () -> Date
    let settleDelay: Duration
    private var sequence: Int
    private let appVersion: String
    private let build: String
    private let flavor: String
    private var titles: [ActivityTarget: String] = [:]
    private var titleOrder: [ActivityTarget] = []
    var sessionStart: Date?
    var sessionActions = 0
    var layerTimes: [FocusLayer: Date] = [:]
    var settled: FocusSpot?
    var pending: PendingFocus?
    var settleTask: Task<Void, Never>?
    var selections: [FocusArea: @MainActor () -> FocusedItem?] = [:]
    var healthStates: [String: String] = [:]

    public init(
        recorder: any ActivityRecorder = NoActivity(),
        focus: FocusModel? = nil,
        firstSequence: Int = 0,
        appVersion: String = "",
        build: String = "",
        flavor: String = "dev",
        settle: Duration = .milliseconds(400),
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.recorder = recorder
        self.focus = focus
        sequence = firstSequence
        self.appVersion = appVersion
        self.build = build
        self.flavor = flavor
        settleDelay = settle
        self.now = now
        focus?.activity = self
    }

    public func log(
        _ name: String,
        _ kind: ActivityKind = .intent,
        target: ActivityTarget? = nil,
        outcome: ActivityOutcome? = nil,
        ms: Int? = nil,
        corr: String? = nil,
        label: String? = nil,
        origin explicit: ActivityOrigin? = nil,
        p properties: [String: ActivityValue] = [:]
    ) {
        if kind != .system, pending != nil { flushFocus() }
        let origin = resolve(kind, explicit: explicit, name: name)
        if let target, let label { remember(label, for: target) }
        let presented = focus?.isPresented == true && kind != .system
        sequence += 1
        let event = ActivityEvent(
            name: name,
            actor: origin.actor,
            source: origin.source,
            time: now(),
            sequence: sequence,
            session: kind == .system ? nil : session,
            run: origin.run,
            command: origin.command?.rawValue,
            focusArea: presented ? focus?.area.name : nil,
            focusLayer: presented ? focus?.layer.name : nil,
            target: target,
            outcome: outcome,
            milliseconds: ms,
            correlation: corr,
            properties: origin.client.map { properties.merging(["client": .string($0)]) { kept, _ in kept } } ?? properties,
            appVersion: appVersion,
            build: build,
            flavor: flavor
        )
        if kind == .intent, session != nil { sessionActions += 1 }
        recorder.record(event)
        let summary = [name, origin.actor.rawValue, origin.source.rawValue, origin.command?.rawValue ?? "-", outcome?.rawValue ?? "-"]
        StateLog.state.debug("activity \(summary.joined(separator: " "), privacy: .public)")
    }

    public func title(for target: ActivityTarget) -> String? {
        titles[target]
    }

    public func remember(_ title: String, for target: ActivityTarget) {
        if titles.updateValue(title, forKey: target) == nil {
            titleOrder.append(target)
        }
        guard titleOrder.count > Self.titleLimit else { return }
        let dropped = titleOrder.prefix(titleOrder.count - Self.titleLimit)
        for target in dropped { titles[target] = nil }
        titleOrder.removeFirst(dropped.count)
    }

    public func correlation() -> String {
        "w_" + String(UInt32.random(in: .min ... .max), radix: 36)
    }

    public func milliseconds(since start: Date) -> Int {
        Int((now().timeIntervalSince(start) * 1000).rounded())
    }

    private func resolve(_ kind: ActivityKind, explicit: ActivityOrigin?, name: String) -> ActivityOrigin {
        if kind == .system { return .system }
        if let origin = explicit ?? ActivityOrigin.current { return origin }
        if kind == .intent {
            StateLog.state.fault("Intent event \(name, privacy: .public) has no origin")
            assertionFailure("Intent event \(name) has no origin")
        }
        return .system
    }

    private static let titleLimit = 2_000
}
