@testable import DeckCalendar
import DeckCore
import Foundation
import Testing

struct EventIdentityTests {
    @Test func roundTripsIdentifierAndOccurrence() {
        let occurrence = Date(timeIntervalSince1970: 1_796_000_400)
        let id = EventIdentity.encode(identifier: "ABC:123@google.com", occurrence: occurrence)
        let decoded = EventIdentity.decode(id)
        #expect(decoded?.identifier == "ABC:123@google.com")
        #expect(decoded?.occurrence == occurrence)
    }

    @Test func rejectsForeignIds() {
        #expect(EventIdentity.decode(EventID("no-separator")) == nil)
        #expect(EventIdentity.decode(EventID("@123")) == nil)
    }
}
