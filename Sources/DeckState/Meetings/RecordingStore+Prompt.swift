import DeckCore
import Foundation

extension RecordingStore {
    public func skipPrompt() {
        guard case .prompt = phase else { return }
        closePrompt("skipped")
        phase = .idle
    }

    func closePrompt(_ result: String) {
        guard case let .prompt(event) = phase else { return }
        var properties: [String: ActivityValue] = ["result": .string(result)]
        if let promptedAt { properties["latency_s"] = .int(Int(now().timeIntervalSince(promptedAt))) }
        activity.log("recording.prompt_closed", result == "expired" ? .system : .intent, target: .event(event.id), p: properties)
        promptedAt = nil
        leavePrompt(cancelled: result != "recorded")
    }

    func leavePrompt(cancelled: Bool = false) {
        promptExpiry?.cancel()
        promptExpiry = nil
        focus.remove(.recordingPrompt, cancelled: cancelled)
    }

    func receive(_ status: RecordingStatus) {
        guard isRecording else { return }
        logWarnings(from: self.status.warnings, to: status.warnings)
        self.status = status
        guard status.isRecording, !levels.isEmpty else { return }
        levels.append(max(status.micLevel, status.systemLevel))
        levels.removeFirst()
    }

    // Summoning the overlay resets every focus layer, which would hand R and Esc back to the board.
    func restorePromptFocus() {
        guard case .prompt = phase, focus.layer != .recordingPrompt else { return }
        focus.push(.recordingPrompt)
    }

    func expirePrompt(_ event: EventID) {
        guard case let .prompt(current) = phase, current.id == event else { return }
        closePrompt("expired")
        phase = .idle
    }
}
