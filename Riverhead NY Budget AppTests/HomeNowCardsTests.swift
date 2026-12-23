import Foundation
import Testing
@testable import Riverhead_NY_Budget_App

/// The home screen's Town tax and Town Hall cards, checked against the figures
/// the website's home page prints for the same inputs (web/scripts/verify-home.mjs
/// checks the website's side). Fixtures, not the bundled files, so a data sync
/// cannot break these tests.
struct HomeNowCardsTests {
    private func townWide(_ json: String) throws -> BudgetStageTownWide {
        try JSONDecoder().decode(BudgetStageTownWide.self, from: Data(json.utf8))
    }

    @Test func typicalHomeIsTheMedianAtTheUniformPercentRoundedToHundreds() {
        // 2026 final roll: median one-family market value $598,965 at 7.73%.
        #expect(TypicalTownTax.typicalAssessed(median: 598_965, uniformPercent: 7.73) == 46_300)
        #expect(TypicalTownTax.typicalAssessed(median: 598_965, uniformPercent: nil) == nil)
        #expect(TypicalTownTax.typicalAssessed(median: 0, uniformPercent: 7.73) == nil)
    }

    @Test func typicalTaxMatchesTheWebsiteFor2027() throws {
        let current = try townWide("""
        {"appropriations": 81129356, "priorAppropriations": 77958942, "levy": 62238344, "priorLevy": 61178292,
         "rate": 72.487, "priorRate": 71.598,
         "fundRates": {"A01": {"rate": 62.71, "priorRate": 61.948}, "DA1": {"rate": 8.893, "priorRate": 8.695},
                       "SL1": {"rate": 0.884, "priorRate": 0.955}}}
        """)
        let prior = try townWide("""
        {"appropriations": 77958942, "priorAppropriations": 73529029, "levy": 61178292, "priorLevy": 56783579,
         "rate": 71.598, "priorRate": 67.031}
        """)
        let e = try #require(TypicalTownTax.make(year: 2027, current: current, prior: prior, median: 598_965, uniformPercent: 7.73))

        #expect(e.assessed == 46_300)
        #expect(e.priorYear == 2026)
        // The website: $3,356, up $41 (1.2%) from $3,315, about $280 a month.
        #expect(e.tax.rounded() == 3_356)
        #expect(e.priorTax.rounded() == 3_315)
        #expect(e.change.rounded() == 41)
        #expect(String(format: "%.1f", e.change / e.priorTax * 100) == "1.2")
        #expect((e.tax / 12).rounded() == 280)
        // General Fund $2,903, Highway Fund $412, Street Lighting $41: they add up to the bill.
        #expect(e.generalFund.rounded() == 2_903)
        #expect(e.highway.rounded() == 412)
        #expect(e.streetLighting.rounded() == 41)
        #expect(abs(e.generalFund + e.highway + e.streetLighting - e.tax) < 0.01)
    }

    @Test func missingFundRatesGiveNoEstimate() throws {
        let noFunds = try townWide("""
        {"appropriations": 1, "priorAppropriations": 1, "levy": 1, "priorLevy": 1, "rate": 72.487, "priorRate": 71.598}
        """)
        #expect(TypicalTownTax.make(year: 2027, current: noFunds, prior: noFunds, median: 598_965, uniformPercent: 7.73) == nil)
    }

    @Test func voteSummaryReadsAsTheWebsiteDoes() {
        #expect(TownHallText.voteSummary(total: 58, unanimous: 58, contested: 0, failed: 0, tabled: 0)
                == "58 resolutions, all adopted unanimously")
        #expect(TownHallText.voteSummary(total: 30, unanimous: 27, contested: 2, failed: 0, tabled: 1)
                == "30 resolutions: 27 unanimous, 2 split, 1 tabled")
        #expect(TownHallText.voteSummary(total: 1, unanimous: 0, contested: 1, failed: 0, tabled: 0)
                == "1 resolution: 1 split")
    }

    @Test func latestLineSaysWhenVotesAreNotInTheMinutes() throws {
        func meeting(_ voteSource: String?) throws -> MeetingSummary {
            let source = voteSource.map { #", "voteSource": "\#($0)""# } ?? ""
            let json = #"{"slug": "2026-12-15", "date": "December 15, 2026", "type": "Regular Meeting", "total": 58, "unanimous": 58, "contested": 0, "failed": 0, "tabled": 0\#(source)}"#
            return try JSONDecoder().decode(MeetingSummary.self, from: Data(json.utf8))
        }
        let withMinutes = try meeting("minutes")
        let beforeMinutes = try meeting(nil)
        #expect(TownHallText.latestLine(withMinutes)
                == "The December 15, 2026 regular meeting: 58 resolutions, all adopted unanimously.")
        #expect(TownHallText.latestLine(beforeMinutes)
                == "The December 15, 2026 regular meeting: its votes are not in the published minutes yet.")
    }

    /// A date that is only on the Board's calendar is not a posted meeting: the
    /// votes screen's Coming up card does not list it, so the home card must not
    /// send a resident there for its agenda.
    @Test func calendarOnlyDatesAreNotPostedMeetings() throws {
        func schedule(dates: String, meetings: String) throws -> MeetingSchedule {
            let json = """
            {"source": {"title": "Agendas and minutes", "url": "https://example.com/agendas"},
             "scheduleSource": {"title": "Town Board meeting schedule", "url": "https://example.com/schedule"},
             "generatedAt": "2099-01-01",
             "officialScheduleDates": \(dates),
             "meetings": \(meetings)}
            """
            return try JSONDecoder().decode(MeetingSchedule.self, from: Data(json.utf8))
        }

        let calendarOnly = try schedule(dates: #"["2099-01-06", "2099-01-20"]"#, meetings: "[]")
        let fromCalendar = try #require(TownHallText.nextMeeting(in: calendarOnly, todayKey: "2099-01-01"))
        #expect(fromCalendar.posted == false)
        #expect(fromCalendar.day == "2099-01-06")
        #expect(TownHallText.calendarOnlyLine(fromCalendar)
                == "Tuesday, January 6, 2099, on the Board's calendar. No agenda is posted yet.")

        let posted = try schedule(
            dates: #"["2099-01-06"]"#,
            meetings: #"[{"slug": "2099-01-06", "date": "2099-01-06", "startDateTime": "2099-01-06T14:00:00Z", "type": "Town Board Meeting", "agendaPublished": false, "docket": [], "hearings": []}]"#
        )
        let fromPosting = try #require(TownHallText.nextMeeting(in: posted, todayKey: "2099-01-01"))
        #expect(fromPosting.posted)
        #expect(fromPosting.day == "2099-01-06")
        #expect(fromPosting.text.hasPrefix("Tuesday, January 6, 2099"))
        #expect(fromPosting.text.hasSuffix("2:00 PM"))

        let nothingAhead = try schedule(dates: #"["2026-12-15"]"#, meetings: "[]")
        #expect(TownHallText.nextMeeting(in: nothingAhead, todayKey: "2099-01-01") == nil)
    }

    @Test func datesReadInRiverheadsOwnTimezone() {
        #expect(homeLongDate("2026-12-15") == "December 15, 2026")
        #expect(homeLongDate("not a date") == "not a date")
        #expect(homeMonthYear("2026-12-15") == "December 2026")
        #expect(homeMonthYear("2010-01") == "January 2010")
        #expect(homeMonthYear("not a date") == "not a date")
        // 03:30 UTC on December 16 is still December 15 in New York.
        let lateEvening = Date(timeIntervalSince1970: 1_797_391_800) // 2026-12-16T03:30:00Z
        #expect(riverheadTodayKey(lateEvening) == "2026-12-15")
    }

    @Test func calendarLeafShowsTheMonthAndDay() throws {
        let leaf = try #require(homeLeaf("2026-12-05"))
        #expect(leaf.month == "Dec")
        #expect(leaf.day == "5")
        #expect(homeLeaf("2027-01-05T14:00:00Z")?.month == "Jan")
        #expect(homeLeaf("December 5") == nil)
        #expect(homeLeaf("2026-13-05") == nil)
    }
}
