import XCTest
@testable import Atoll

final class ConferenceLinkTests: XCTestCase {
    func testRecognisesKnownServicesAndSubdomains() {
        for link in [
            "https://zoom.us/j/123",
            "https://acme.zoom.us/j/123",
            "https://meet.google.com/abc-defg-hij",
            "https://teams.live.com/meet/1",
            "https://acme.webex.com/meet/x",
            "https://chime.aws/123",
        ] {
            XCTAssertTrue(ConferenceLink.isConference(URL(string: link)!), link)
        }
    }

    func testRejectsLookalikeHostsAndNonMeetingLinks() {
        for link in [
            "https://zoom.us.example.com/j/123",
            "https://notzoom.us/j/1",
            "https://example.com/meet.google.com",
            "mailto:someone@zoom.us",
        ] {
            XCTAssertFalse(ConferenceLink.isConference(URL(string: link)!), link)
        }
    }
}
