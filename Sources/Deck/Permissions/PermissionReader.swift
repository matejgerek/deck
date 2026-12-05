import AVFoundation
import CoreServices
import DeckState
import EventKit
import Foundation

enum PermissionReader {
    static let thingsBundleID = "com.culturedcode.ThingsMac"

    static func current() async -> [Permission] {
        [
            Permission(kind: .calendars, state: calendars),
            Permission(kind: .automation, state: await automation()),
            Permission(kind: .microphone, state: microphone),
            Permission(kind: .audioCapture, state: .unknown),
        ]
    }

    static var calendars: PermissionState {
        switch EKEventStore.authorizationStatus(for: .event) {
        case .fullAccess: .granted
        case .notDetermined: .undetermined
        case .denied, .restricted, .writeOnly: .denied
        @unknown default: .unknown
        }
    }

    static var microphone: PermissionState {
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized: .granted
        case .notDetermined: .undetermined
        case .denied, .restricted: .denied
        @unknown default: .unknown
        }
    }

    static func automation(timeout: Duration = .seconds(2)) async -> PermissionState {
        await withTaskGroup(of: PermissionState.self) { group in
            group.addTask { automationWithoutPrompt() }
            group.addTask {
                try? await Task.sleep(for: timeout)
                return .unknown
            }
            let first = await group.next() ?? .unknown
            group.cancelAll()
            return first
        }
    }

    private static func automationWithoutPrompt() -> PermissionState {
        let target = NSAppleEventDescriptor(bundleIdentifier: thingsBundleID)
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
