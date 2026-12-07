@testable import DeckMeetings
import Foundation
import Testing

struct PiecePlannerTests {
    private let planner = PiecePlanner(limits: FakeTranscriber().limits)

    @Test func shortMeetingsStayInOnePiece() {
        #expect(planner.ranges(for: 120).count == 1)
        #expect(planner.ranges(for: 360).count == 1)
        #expect(planner.ranges(for: 361).count == 2)
    }

    @Test func longMeetingIsCutIntoOverlappingFiveMinutePieces() {
        let duration = 1_929.2
        let ranges = planner.ranges(for: duration)
        #expect(ranges.count == 7)
        #expect(ranges.first?.start == 0)
        #expect(ranges.last?.end == duration)
        for range in ranges {
            #expect(range.end - range.start <= 300)
            #expect(range.end - range.start >= 270)
        }
        for (earlier, later) in zip(ranges, ranges.dropFirst()) {
            #expect(abs(earlier.end - later.start - 15) < 0.001)
        }
    }

    @Test func threeHourMeetingStaysWithinPieceLimits() {
        let ranges = planner.ranges(for: 10_800)
        #expect(ranges.count == 38)
        #expect(ranges.allSatisfy { $0.end - $0.start <= 360 })
        #expect(ranges.last?.end == 10_800)
    }
}
