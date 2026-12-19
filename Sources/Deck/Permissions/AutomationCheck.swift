import CoreServices
import DeckCore
import DeckState
import Foundation

actor AutomationCheck {
    static let things = AutomationCheck(bundleID: PermissionReader.thingsBundleID)

    private let bundleID: String
    private var inFlight: Task<PermissionState, Never>?

    init(bundleID: String) {
        self.bundleID = bundleID
    }

    nonisolated func state(within limit: Duration) async -> PermissionState {
        let state = try? await Deadline.run(within: limit, orThrow: { CancellationError() }, { await self.sharedRead() })
        return state ?? .unknown
    }

    // The system call can't be cancelled, so callers share one read: a hung app holds one thread, not one per check.
    private func sharedRead() async -> PermissionState {
        if let inFlight { return await inFlight.value }
        let read = Task { [bundleID] in
            await withCheckedContinuation { continuation in
                DispatchQueue.global(qos: .userInitiated).async {
                    continuation.resume(returning: Self.readWithoutPrompt(bundleID))
                }
            }
        }
        inFlight = read
        let state = await read.value
        inFlight = nil
        return state
    }

    private static func readWithoutPrompt(_ bundleID: String) -> PermissionState {
        let target = NSAppleEventDescriptor(bundleIdentifier: bundleID)
        guard let descriptor = target.aeDesc else { return .unknown }
        let status = AEDeterminePermissionToAutomateTarget(descriptor, AEEventClass(typeWildCard), AEEventID(typeWildCard), false)
        switch status {
        case noErr: return .granted
        case OSStatus(errAEEventNotPermitted): return .denied
        case OSStatus(errAEEventWouldRequireUserConsent): return .undetermined
        default: return .unknown
        }
    }
}
