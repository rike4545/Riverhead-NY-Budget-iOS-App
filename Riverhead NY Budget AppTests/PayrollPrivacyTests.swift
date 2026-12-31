import Foundation
import Testing
@testable import Riverhead_NY_Budget_App

/// What the app holds about Town employees, and how it counts them.
struct PayrollPrivacyTests {
    /// The Town's raw payroll reports have personal details the website leaves out. Any file in the app's folder ships inside
    /// the app, so a report there is published even if no screen shows it.
    @Test func noRawPayrollReportShipsInTheApp() throws {
        let files = Bundle.main.paths(forResourcesOfType: "csv", inDirectory: nil).map { URL(fileURLWithPath: $0) }
        #expect(!files.isEmpty, "The app has other CSVs, so none here means this test is looking in the wrong place")
        for file in files {
            let header = try String(contentsOf: file, encoding: .utf8).prefix { !$0.isNewline }.lowercased()
            for column in ["file number", "termination", "fmla", "work comp", "wrkcomp", "sick", "covid"] {
                #expect(!header.contains(column), "\(file.lastPathComponent) has a “\(column)” column")
            }
        }
    }

    /// The website publishes no payroll file number, and the app's copy has none either.
    @Test func payrollRecordsHaveNoFileNumbers() throws {
        let url = try #require(Bundle.main.url(forResource: "payroll-records", withExtension: "json"))
        let file = try #require(JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        let records = try #require(file["records"] as? [[String: Any]])
        #expect(records.count > 4_000)
        #expect(records.allSatisfy { $0["f"] == nil })
    }

    /// A name the reports write two ways, such as with a new surname, is one person: paid once a year, never leaving and
    /// joining in the same January.
    @Test func aPersonHasOneRowAYear() {
        let rows = PayrollData.rows
        #expect(rows.contains { $0.w != nil })
        #expect(Dictionary(grouping: rows) { "\($0.y)|\($0.person)" }.allSatisfy { $0.value.count == 1 })
        #expect(PayrollData.latestByPerson.count == Set(rows.map(\.person)).count)
        #expect(PayrollData.latestByPerson.count < Set(rows.map(\.n)).count)
    }

    /// Workforce Analytics once said the Town paid $67.7 million in 2023, twice what the reports add up to, and 802 people.
    @Test func workforceFiguresComeFromTheRecords() throws {
        let years = WorkforceFigures.current.years
        #expect(years.map(\.year) == Array(2018...2025))
        let in2023 = try #require(years.first { $0.year == 2023 })
        #expect(in2023.headcount == 566)
        #expect(abs(in2023.gross - 33_844_962) < 1)
        // The website's turnover for 2022: 71 people left and 76 joined, where names written two ways had made it 100 and 105.
        let in2022 = try #require(years.first { $0.year == 2022 })
        #expect(in2022.left == 71 && in2022.joined == 76)
        for year in years { #expect(abs(year.regular + year.overtime + year.other - year.gross) < 0.01) }
        #expect(WorkforceFigures.current.unions.map(\.code) == ["PBA", "SOA", "CSE"])
    }

    /// The Separation Pay screen says how few officers its finding about overtime rests on.
    @Test func endOfCareerOvertimeSaysHowManyItRestsOn() {
        let (left, compared, above) = SeparationPay.endOfCareerOvertime
        #expect(left == 23 && compared == 3 && above == 1)
        #expect(SeparationPay.overtimeFinding.contains("only three have a full last year to compare"))
        #expect(SeparationPay.summary.separations == 235)
    }

    /// In search too, an employee starts with the year's total. The rest is there when the search asked about it.
    @Test func anEmployeesResultStartsWithTheTotal() {
        let officer = "Police Officer · Squad 4 - Police · 2025 gross pay · $6,512 overtime"
        #expect(SearchResultLine.text(officer, kind: "payroll", terms: ["example"]) == "2025 gross pay")
        #expect(SearchResultLine.text(officer, kind: "payroll", terms: ["example", "police"]) == "Police Officer · Squad 4 - Police · 2025 gross pay")
        #expect(SearchResultLine.text(officer, kind: "payroll", terms: ["overtime"]) == "2025 gross pay · $6,512 overtime")
        let clerk = "Senior Clerk · CSEA · 2026 authorized salary · $2,000 raise from 2025 (+3.0%)"
        #expect(SearchResultLine.text(clerk, kind: "salary", terms: ["raise"]) == "2026 authorized salary · $2,000 raise from 2025 (+3.0%)")
        #expect(SearchResultLine.text("Adopts the salary list", kind: "resolution", terms: ["list"]) == "Adopts the salary list")
    }
}
