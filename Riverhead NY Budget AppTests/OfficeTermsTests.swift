import Foundation
import Testing
@testable import Riverhead_NY_Budget_App

/// Who holds each elected office, and until when. A fixture rather than the
/// bundled file, so a data sync after an election cannot break these tests.
struct OfficeTermsTests {
    private static let json = #"""
    {
      "title": "Riverhead's elected officials and their terms",
      "checked": "2026-12-22",
      "about": "A cut-down copy of web/public/data/office-terms.json.",
      "offices": {
        "supervisor": {"title": "Supervisor", "seats": 1, "years": 2, "sources": ["audit"]},
        "council": {"title": "Council Member", "seats": 4, "years": 4, "sources": ["audit"]},
        "clerk": {"title": "Town Clerk", "seats": 1, "years": 4, "sources": ["audit"]}
      },
      "terms": [
        {"last": "Wooten", "name": "James Wooten", "office": "clerk", "elected": "2023-11-07", "starts": "2024-01-01", "ends": "2027-12-31", "sources": ["boe2023"]},
        {"last": "Halpin", "name": "Jerry Halpin", "office": "supervisor", "elected": "2025-11-04", "starts": "2026-01-01", "ends": "2026-12-31", "shortened": true, "sources": ["boe2025"]},
        {"last": "Halpin", "name": "Jerry Halpin", "office": "supervisor", "elected": "2026-11-03", "starts": "2027-01-01", "ends": "2028-12-31", "unofficial": true, "sources": ["boe2026"]},
        {"last": "Rothwell", "name": "Kenneth Rothwell", "office": "council", "appointed": "2021-01-05", "starts": "2021-01-06", "ends": "2021-12-31", "sources": ["min2021"]},
        {"last": "Rothwell", "name": "Kenneth Rothwell", "office": "council", "elected": "2025-11-04", "starts": "2026-01-01", "ends": "2028-12-31", "shortened": true, "sources": ["boe2025"]},
        {"last": "Hubbard", "name": "Timothy Hubbard", "office": "supervisor", "elected": "2023-11-07", "starts": "2024-01-01", "ends": "2025-12-31", "sources": ["boe2023"]},
        {"last": "Wooten", "name": "James Wooten", "office": "council", "elected": "2015-11-03", "starts": "2016-01-01", "ends": "2019-12-31", "sources": ["boe2015"]}
      ],
      "boardSince": {"about": "Month and year.", "Wooten": "2008-01"},
      "vacancies": [],
      "sources": {"audit": {"label": "Audit", "url": "https://example.com"}}
    }
    """#

    private static func terms() throws -> OfficeTerms {
        try JSONDecoder().decode(OfficeTerms.self, from: Data(json.utf8))
    }

    @Test func officialsInOfficeAreListedBoardFirst() throws {
        let terms = try Self.terms()
        #expect(terms.inOffice(on: "2026-12-23").map(\.last) == ["Halpin", "Rothwell", "Wooten"])
        #expect(terms.inOffice(on: "2026-12-23").map(terms.title) == ["Supervisor", "Council Member", "Town Clerk"])
        // The last day of a term counts, and the next day belongs to the next one.
        #expect(terms.inOffice(on: "2026-12-31").first?.ends == "2026-12-31")
        #expect(terms.inOffice(on: "2027-01-01").first?.ends == "2028-12-31")
    }

    @Test func aTermAlreadyWonFollowsTheCurrentOne() throws {
        let terms = try Self.terms()
        let halpin = try #require(terms.boardTerm(of: "Halpin", on: "2026-12-23"))
        #expect(halpin.years == "2026")
        let next = try #require(terms.next(after: halpin))
        #expect(next.years == "2027–2028")
        #expect(next.unofficial == true)
        #expect(terms.next(after: next) == nil)
    }

    @Test func formerMembersKeepTheirLastTerm() throws {
        let terms = try Self.terms()
        #expect(terms.boardTerm(of: "Hubbard", on: "2026-12-23")?.ends == "2025-12-31")
        // Now the Town Clerk, but last on the Board in 2019.
        #expect(terms.boardTerm(of: "Wooten", on: "2026-12-23")?.ends == "2019-12-31")
        #expect(terms.boardTerm(of: "Nobody", on: "2026-12-23") == nil)
    }

    @Test func serviceIsCountedFromTheFirstDayOnTheBoard() throws {
        let terms = try Self.terms()
        #expect(terms.joinedBoard("Rothwell") == "2021-01-06")
        #expect(terms.joinedBoard("Wooten") == "2008-01")
        #expect(terms.joinedBoard("Nobody") == nil)
    }

    @Test func aScreenSaysWhenATermEnds() throws {
        let terms = try Self.terms()
        #expect(terms.endsLine("Jerome (Jerry) Halpin", on: "2026-12-23")
            == "Term ends December 31, 2026; re-elected through December 31, 2028, on a count the County still marks unofficial")
        #expect(terms.endsLine("Jerome (Jerry) Halpin", on: "2027-01-01") == "Term ends December 31, 2028")
        // Now the Town Clerk; the Council term that ended in 2019 is left out.
        #expect(terms.endsLine("James M. Wooten", on: "2026-12-23") == "Term ends December 31, 2027")
        // A former Supervisor holds no office now.
        #expect(terms.endsLine("Timothy C. Hubbard", on: "2026-12-23") == nil)
    }

    @Test func theBallotIsTheTuesdayAfterTheFirstMondayInNovember() throws {
        #expect([2025, 2026, 2027, 2028].map(OfficeTerms.electionDay) == ["2025-11-04", "2026-11-03", "2027-11-02", "2028-11-07"])
        let rothwell = try #require(try Self.terms().boardTerm(of: "Rothwell", on: "2026-12-23"))
        #expect(rothwell.ballotDay == "2028-11-07")
    }

    @Test func daysReadAsNoonInRiverhead() throws {
        #expect(riverheadTodayKey(try #require(OfficeTerms.date("2026-12-31"))) == "2026-12-31")
        #expect(riverheadTodayKey(try #require(OfficeTerms.date("2010-01"))) == "2010-01-01")
        #expect(OfficeTerms.date("soon") == nil)
    }

    @Test func theCountToAnElectionChangesAtMidnightInRiverhead() throws {
        let election = try #require(OfficeTerms.date("2028-11-07"))
        func count(_ moment: String) throws -> Int {
            OfficeTerms.daysUntil(election, from: try #require(ISO8601DateFormatter().date(from: moment)))
        }
        // The same all day long: just after midnight, at noon, in the afternoon and just before midnight.
        for time in ["05:01", "17:00", "20:30"] { #expect(try count("2026-12-24T\(time):00Z") == 684) }
        #expect(try count("2026-12-25T04:59:00Z") == 684)
        #expect(try count("2026-12-25T05:01:00Z") == 683)
        // The evening before is still the day before, and the morning after is not election day.
        #expect(try count("2028-11-07T04:30:00Z") == 1)
        #expect(try count("2028-11-07T13:00:00Z") == 0)
        #expect(try count("2028-11-07T23:30:00Z") == 0)
        #expect(try count("2028-11-08T13:00:00Z") == -1)
        // March 14, 2027, when the clocks go forward, is only 23 hours long, and still a whole day.
        let saturday = try count("2027-03-14T04:30:00Z"), sunday = try count("2027-03-15T03:30:00Z")
        #expect(saturday - sunday == 1)
    }
}
