import Foundation
import Testing
@testable import Riverhead_NY_Budget_App

struct PayrollParityContractTests {
    @Test func sharedPayrollBundleCoversCurrentWebYears() throws {
        guard let url = Bundle.main.url(forResource: "payroll-records", withExtension: "json") else {
            Issue.record("Missing payroll-records.json from test bundle")
            return
        }
        let data = try Data(contentsOf: url)
        struct File: Decodable { let count: Int; let records: [Row] }
        struct Row: Decodable { let y: Int }
        let decoded = try JSONDecoder().decode(File.self, from: data)
        #expect(decoded.count == decoded.records.count)
        #expect(decoded.count == 4_444)
        #expect(decoded.records.map(\.y).min() == 2018)
        #expect(decoded.records.map(\.y).max() == 2025)
    }

    /// The salary file's yearly changes are found by their exact column headings, "Δ vs Prev Year" and "% vs Prev Year".
    /// A heading changed in the code alone would empty the year-over-year figures without an error.
    @MainActor
    @Test func salaryFileGivesYearOverYearChanges() throws {
        let url = try #require(Bundle.main.url(
            forResource: "salary_excerpt_2021_2026_app_ready_with_elected_officials_police_highway_2021_2026",
            withExtension: "csv"
        ))
        let model = RBSalaryInsightsModel()
        model.load(from: url)
        #expect(model.errorMessage == nil)
        #expect(model.rows.contains { $0.deltaPrevYear != nil && $0.pctPrevYear != nil })
    }

    @Test func actualPayrollContractDecodesCompactWebSchema() throws {
        let json = #"""
        {"count":1,"records":[{"y":2025,"n":"Example Employee","d":"Police","t":"Police Officer","c":"PBA","u":"PBA","r":100000,"o":25000,"g":130000,"w":"Example-Later Employee","k":[1000,2000,0,0,2000],"i":""}]}
        """#
        struct File: Decodable { let count: Int; let records: [Row] }
        struct Row: Decodable {
            let y: Int; let n: String; let d: String; let t: String; let c: String; let u: String
            let r: Double; let o: Double; let g: Double; let w: String?; let k: [Double]?; let i: String?
        }
        let decoded = try JSONDecoder().decode(File.self, from: Data(json.utf8))
        #expect(decoded.count == 1)
        #expect(decoded.records[0].g == 130_000)
        #expect(decoded.records[0].w == "Example-Later Employee")
        #expect(decoded.records[0].g - decoded.records[0].r - decoded.records[0].o == 5_000)
    }

    /// The website's marks: upper case is from a Board resolution of the year, lower case from another year.
    @Test func titleSourcesReadAsTheWebsiteMarksThem() {
        #expect(PayrollFieldSource.title(flags: nil) == nil)
        #expect(PayrollFieldSource.title(flags: "ch") == nil)
        #expect(PayrollFieldSource.title(flags: "dcT") == "Jan. list")
        #expect(PayrollFieldSource.title(flags: "T", resolution: "2018-522") == "Res. 2018-522")
        // Two jobs in one year: the January list's, then the one a vote gave.
        #expect(PayrollFieldSource.title(flags: "dcTL", resolution: "2020-379") == "Jan. list, Res. 2020-379")
        #expect(PayrollFieldSource.title(flags: "dt") == "carried")
        #expect(PayrollFieldSource.department(flags: "dcT") == "carried")
        #expect(PayrollFieldSource.department(flags: "cTD") == "Jan. list")
        #expect(PayrollFieldSource.department(flags: "T") == nil)
    }

    /// Each sworn officer counts once a year, at the rank held longer, and the rank says which unit.
    @Test func overtimeByRankTakesOneJobAPerson() {
        #expect(OvertimeStaffing.unit(of: "Police Officer") == "PBA" && OvertimeStaffing.unit(of: "Detective") == "PBA")
        #expect(OvertimeStaffing.unit(of: "Police Sergeant") == "SOA" && OvertimeStaffing.unit(of: "Detective Sergeant") == "SOA")
        let trends = OvertimeStaffing.trends
        #expect(trends.contains { $0.title == "Police Officer" && $0.union == "PBA" })
        #expect(trends.allSatisfy { !$0.title.contains(";") })
        #expect(Set(trends.map(\.title)).count == trends.count)
        // Nobody bundled has a title carried from another year counted at a rank.
        let sworn = PayrollData.rows.filter { $0.y >= OvertimeStaffing.titleDataFrom && OvertimeStaffing.swornUnions.contains($0.u ?? "") && $0.r > 0 && !$0.titleIsCarried && !$0.job.isEmpty }
        #expect(trends.reduce(0) { $0 + $1.years.reduce(0) { $0 + $1.headcount } } <= sworn.count)
    }

    /// With no union code, the job says who residents elect and who sits on an appointed board.
    @Test func separationGroupsReadTheBoardsOwnTitles() throws {
        func group(_ title: String, longer: String? = nil, payClass: String = "") throws -> String {
            let record: [String: Any] = ["y": 2021, "n": "Example", "d": "", "t": title, "c": payClass, "u": "", "r": 1, "o": 0, "g": 1].merging(longer.map { ["j": $0] } ?? [:]) { $1 }
            return SeparationPay.group(of: try JSONDecoder().decode(PayrollRow.self, from: JSONSerialization.data(withJSONObject: record)))
        }
        for title in ["Councilwoman", "Town Supervisor", "Town Clerk", "Town Justice", "Assessor, Chairperson", "Receiver of Taxes", "Superintendent of Highways"] { #expect(try group(title) == "ELE", "\(title)") }
        for title in ["Member, Planning Board", "Chair, Zoning Board of Appeals", "Member of Planning Board"] { #expect(try group(title) == "APT", "\(title)") }
        #expect(try group("Chief of Police; Emergency Services Coordinator", longer: "Chief of Police", payClass: "DEPT HEAD") == "~appointed")
        #expect(try group("Assessment Clerk") == "~unknown")
    }

    @Test func authorizedSalaryContractKeepsActualAndAuthorizedSeparate() throws {
        let json = #"""
        {"source":{"title":"Town Board resolution","url":"https://example.com"},"year":2026,"note":"Base salary only","count":1,"totalAuthorized":120000,"byGroup":[{"group":"PBA","headcount":1,"authorized":120000}],"records":[{"name":"Example Employee","grade":"","title":"Police Officer","department":"Police","group":"PBA","resolution":"2026-1","annual":120000,"hourly":null,"isStipend":false,"actualYear":2025,"actualRegular":110000,"actualOvertime":20000,"actualGross":135000}]}
        """#
        struct File: Decodable {
            struct Source: Decodable { let title: String; let url: String }
            struct Group: Decodable { let group: String; let headcount: Int; let authorized: Double }
            struct Row: Decodable { let annual: Double; let actualYear: Int?; let actualGross: Double? }
            let source: Source; let year: Int; let note: String; let count: Int; let totalAuthorized: Double; let byGroup: [Group]; let records: [Row]
        }
        let decoded = try JSONDecoder().decode(File.self, from: Data(json.utf8))
        #expect(decoded.records[0].annual == 120_000)
        #expect(decoded.records[0].actualGross == 135_000)
        #expect(decoded.records[0].actualYear == 2025)
    }
}
