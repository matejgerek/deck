import Foundation

extension Task where Success == Never, Failure == Never {
    static func checkCancellation(or error: MeetingsError) throws(MeetingsError) {
        if isCancelled { throw error }
    }
}
