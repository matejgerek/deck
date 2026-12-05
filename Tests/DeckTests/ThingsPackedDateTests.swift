import DeckCore
@testable import DeckThings
import Testing

struct ThingsPackedDateTests {
    @Test func encodesDaysLikeThings() {
        #expect(ThingsPackedDate.encode(Day(year: 2026, month: 12, day: 5)) == 132_825_728)
        #expect(ThingsPackedDate.encode(Day(year: 2026, month: 12, day: 6)) == 132_825_856)
    }

    @Test func decodesWhatItEncodes() {
        let day = Day(year: 2027, month: 2, day: 28)
        #expect(ThingsPackedDate.decode(ThingsPackedDate.encode(day)) == day)
        #expect(ThingsPackedDate.decode(132_825_728) == Day(year: 2026, month: 12, day: 5))
    }

    @Test func rejectsNonsense() {
        #expect(ThingsPackedDate.decode(0) == nil)
    }

    @Test func decodesReminderTimes() {
        #expect(ThingsReminderTime.decode(469_762_048) == TimeOfDay(hour: 7, minute: 0))
        #expect(ThingsReminderTime.decode(490_733_568) == TimeOfDay(hour: 7, minute: 20))
        #expect(ThingsReminderTime.decode(1_048_576) == TimeOfDay(hour: 0, minute: 1))
    }
}
