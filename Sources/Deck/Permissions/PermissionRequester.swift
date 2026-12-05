import AppKit
import AVFoundation
import CoreServices
import DeckCapture
import DeckState
import EventKit
import Foundation

enum PermissionRequester {
    static func request(_ kind: PermissionKind) async {
        switch kind {
        case .calendars:
            _ = try? await EKEventStore().requestFullAccessToEvents()
        case .microphone:
            _ = await AVCaptureDevice.requestAccess(for: .audio)
        case .automation:
            await requestAutomation()
        case .audioCapture:
            _ = await AudioCaptureAccess.request()
        case .thingsData:
            break
        }
    }

    private static func requestAutomation() async {
        if NSRunningApplication.runningApplications(withBundleIdentifier: PermissionReader.thingsBundleID).isEmpty,
           let app = NSWorkspace.shared.urlForApplication(withBundleIdentifier: PermissionReader.thingsBundleID) {
            let configuration = NSWorkspace.OpenConfiguration()
            configuration.activates = false
            _ = try? await NSWorkspace.shared.openApplication(at: app, configuration: configuration)
        }
        await Task.detached {
            let target = NSAppleEventDescriptor(bundleIdentifier: PermissionReader.thingsBundleID)
            guard let descriptor = target.aeDesc else { return }
            _ = AEDeterminePermissionToAutomateTarget(descriptor, AEEventClass(typeWildCard), AEEventID(typeWildCard), true)
        }.value
    }
}
