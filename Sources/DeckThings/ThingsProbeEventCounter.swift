import Foundation

actor ThingsProbeEventCounter {
    private(set) var count = 0

    func increment() {
        count += 1
    }
}
