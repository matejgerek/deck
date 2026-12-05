import AppKit
import AVFoundation
import CoreServices
import DeckCapture
import DeckState
import DeckThings
import EventKit
import Foundation

enum PermissionReader {
    static let thingsBundleID = "com.culturedcode.ThingsMac"

    static func current() async -> [Permission] {
        [
            thingsData,
            Permission(kind: .automation, state: await automation(), detail: automationDetail),
            Permission(kind: .calendars, state: calendars),
            Permission(kind: .microphone, state: microphone),
            audioCapture,
        ]
    }

    static var thingsData: Permission {
        switch ThingsDatabaseLocator().access() {
        case .readable:
            Permission(kind: .thingsData, state: .granted)
        case .blocked:
            Permission(kind: .thingsData, state: .denied, detail: "Turn on Deck under Full Disk Access")
        case .notOpened:
            Permission(kind: .thingsData, state: .unknown, detail: "Open Things once, then come back")
        case .notInstalled:
            Permission(kind: .thingsData, state: .unknown, detail: "Things 3 isn't installed")
        }
    }

    private static var automationDetail: String? {
        NSRunningApplication.runningApplications(withBundleIdentifier: thingsBundleID).isEmpty
            ? "Open Things to check this"
            : nil
    }

    static var audioCapture: Permission {
        switch AudioCaptureAccess.status {
        case .granted: Permission(kind: .audioCapture, state: .granted)
        case .denied: Permission(kind: .audioCapture, state: .denied)
        case .notDetermined: Permission(kind: .audioCapture, state: .undetermined)
        case .unknown: Permission(kind: .audioCapture, state: .unknown, detail: "macOS asks the first time you record")
        }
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
