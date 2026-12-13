import DeckCore
import Foundation

extension RecordingStore {
    func logPrompted(_ event: CalendarEvent, trigger: String) {
        promptedAt = now()
        activity.log(
            "recording.prompted",
            .system,
            target: .event(event.id),
            label: event.title,
            p: [
                "trigger": .string(trigger),
                "minutes_since_start": .int(Int(now().timeIntervalSince(event.start) / 60)),
                "has_call_link": .bool(event.callLink != nil),
            ]
        )
    }

    func logStarted(_ session: RecordingSession, error: (any Error)?) {
        let via = startVia ?? "key"
        var properties: [String: ActivityValue] = ["via": .string(via), "adhoc": .bool(session.event == nil)]
        var elapsed: Int?
        if let startRequested {
            elapsed = activity.milliseconds(since: startRequested)
            properties["start_ms"] = elapsed.map(ActivityValue.int)
        }
        if let error { properties["error"] = .string(ActivityError.code(error)) }
        activity.log(
            "recording.started",
            via == "resume" ? .system : .intent,
            target: session.meeting.map(ActivityTarget.meeting),
            outcome: error.map(ActivityError.outcome) ?? .ok,
            ms: elapsed,
            p: properties
        )
        startVia = nil
        startRequested = nil
    }

    func logStopped(_ session: RecordingSession, error: (any Error)?) {
        let via = stopVia ?? "key"
        var properties: [String: ActivityValue] = ["via": .string(via), "duration_s": .int(Int(session.length.timeInterval))]
        if let error { properties["error"] = .string(ActivityError.code(error)) }
        let automatic = via == "call_ended" || via == "quiet"
        activity.log(
            "recording.stopped",
            automatic ? .system : .intent,
            target: session.meeting.map(ActivityTarget.meeting),
            outcome: error.map(ActivityError.outcome) ?? .ok,
            p: properties
        )
        stopVia = nil
    }

    func logReady(_ detail: MeetingDetail) {
        var properties: [String: ActivityValue] = [
            "suggestions": .int(detail.suggestions.count),
            "suggestions_for_me": .int(detail.suggestions.filter { $0.owner == .me }.count),
        ]
        if let stoppedAt { properties["since_stop_s"] = .int(Int(now().timeIntervalSince(stoppedAt))) }
        if let cost = detail.cost { properties["cost_usd"] = .double(cost.totalUSD) }
        activity.log("meeting.ready", .system, target: .meeting(detail.meeting.id), label: detail.meeting.title, p: properties)
        stoppedAt = nil
    }

    func logStep(_ report: PipelineStepReport) {
        var properties: [String: ActivityValue] = [
            "step": .string(report.step.rawValue),
            "attempt": .int(report.attempt),
            "will_retry": .bool(report.willRetry),
            "duration_s": .double(report.duration.timeInterval),
        ]
        if let error = report.error { properties["error"] = .string(ActivityError.code(error)) }
        if let status = report.httpStatus { properties["http_status"] = .int(status) }
        if let audio = report.audio { properties["audio_s"] = .double(audio.timeInterval) }
        if let cost = report.costUSD { properties["cost_usd"] = .double(cost) }
        let counts: [(String, Int?)] = [
            ("pieces", report.pieces), ("retried_pieces", report.retriedPieces), ("speakers", report.speakers),
            ("words", report.words), ("suggestions", report.suggestions),
        ]
        for (key, value) in counts {
            if let value { properties[key] = .int(value) }
        }
        let outcome: ActivityOutcome = report.error == nil ? .ok : .failed
        activity.log("pipeline.step_finished", .system, target: .meeting(report.meeting), outcome: outcome, p: properties)
        if report.willRetry {
            activity.log(
                "pipeline.retried",
                .system,
                target: .meeting(report.meeting),
                p: ["step": .string(report.step.rawValue), "via": "backoff"]
            )
        }
    }

    func logWarnings(from old: Set<RecordingWarning>, to new: Set<RecordingWarning>) {
        for warning in old.symmetricDifference(new).sorted(by: { $0.rawValue < $1.rawValue }) {
            activity.log(
                "recording.warning_changed",
                .system,
                target: phase.session?.meeting.map(ActivityTarget.meeting),
                p: ["kind": .string(Self.warningKind(warning)), "on": .bool(new.contains(warning))]
            )
        }
    }

    func logRecovered(_ meeting: Meeting, action: String) {
        activity.log("recording.recovered", .system, target: .meeting(meeting.id), p: ["action": .string(action)])
    }

    private static func warningKind(_ warning: RecordingWarning) -> String {
        switch warning {
        case .micSilent: "mic_silent"
        case .systemAudioSilent: "system_silent"
        case .inputDeviceChanged: "device_changed"
        case .lowDiskSpace: "low_disk"
        case .microphoneUnavailable: "mic_unavailable"
        case .systemAudioUnavailable: "system_unavailable"
        case .writeFailed: "write_failed"
        }
    }
}
