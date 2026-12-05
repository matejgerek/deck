import DeckCore
import Foundation
import Testing

struct CallLinkTests {
    @Test func findsGoogleMeetInNotes() {
        let link = CallLink.detect(in: [nil, "Room 4", "Join: https://meet.google.com/abc-defg-hij?authuser=0 thanks"])
        #expect(link?.service == .googleMeet)
        #expect(link?.url.host() == "meet.google.com")
    }

    @Test func recognisesZoomSubdomainsTeamsAndSlackHuddles() {
        #expect(CallLink.detect(in: ["https://acme.zoom.us/j/123456789?pwd=x"])?.service == .zoom)
        #expect(CallLink.detect(in: ["https://teams.microsoft.com/l/meetup-join/19%3a"])?.service == .teams)
        #expect(CallLink.detect(in: ["https://app.slack.com/huddle/T1/C2"])?.service == .slack)
    }

    @Test func prefersTheEarliestField() {
        let link = CallLink.detect(in: ["https://zoom.us/j/1", "https://meet.google.com/xyz-abcd-efg"])
        #expect(link?.service == .zoom)
    }

    @Test func ignoresOrdinaryLinks() {
        #expect(CallLink.detect(in: ["https://example.com/agenda", "https://slack.com/channels/general", ""]) == nil)
    }
}
