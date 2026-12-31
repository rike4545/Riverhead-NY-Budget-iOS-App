//
//  BudgetStagesTests.swift
//  Riverhead NY Budget AppTests
//
//  The app's budget, overview and tax screens read the newest adopted budget from
//  the bundled BudgetHistory/budget-stages.json, the website's own file. These
//  hold that file to the 2027 Adopted Budget's Summary page (adopted November 17,
//  2026, Resolution 2026-995, 5–0, unchanged from the Preliminary).
//

import Foundation
import Testing
@testable import Riverhead_NY_Budget_App

struct BudgetStagesTests {

    @Test func bundledFileLoads() {
        #expect(BudgetStages.file != nil)
        #expect(BudgetStages.adoptedYears.contains(2026))
    }

    @Test func newestAdoptedYearIsAtLeast2027() throws {
        let year = try #require(BudgetStages.currentYear)
        #expect(year >= 2027)
        #expect(BudgetStages.priorYear == year - 1)
    }

    @Test func adopted2027MatchesItsSummaryPage() throws {
        let doc = try #require(BudgetStages.doc(2027, .adopted))
        #expect(doc.totals.funds == 19)
        #expect(doc.totals.appropriations == 120_854_219)
        #expect(doc.totals.levy == 66_516_005)
        #expect(doc.totals.fundBalance == 5_825_000)

        let gf = try #require(doc.generalFund)
        #expect(gf.appropriations == 71_932_070)
        #expect(gf.levy == 53_784_658)
        #expect(gf.fundBalance == 880_000)

        let tw = try #require(doc.townWide)
        #expect(tw.levy == 62_238_344)
        #expect(tw.rate == 72.487)
        #expect(tw.fundRates?["A01"]?.rate == 62.71)
        #expect(tw.fundRates?["DA1"]?.rate == 8.893)
        #expect(tw.fundRates?["SL1"]?.rate == 0.884)
    }

    @Test func adoptedSeriesReachesTheNewestYear() throws {
        let series = BudgetStages.adoptedSeries(fund: "A01") { $0.appropriations }
        let last = try #require(series.last)
        #expect(last.year == BudgetStages.currentYear)
        #expect(series.contains { $0.year == 2026 && $0.value == 69_113_159 })
    }

    @MainActor @Test func storeUsesTheNewestAdoptedBudget() {
        let store = RBBudgetStore()
        #expect(store.fiscalYearTitle.hasPrefix(String(BudgetStages.currentYear ?? 0)))
        #expect(store.appropriations == BudgetStages.current?.generalFund?.appropriations)
        // The 2027 model tools keep their 2026 starting point.
        #expect(store.modelBaseAppropriations == 69_113_159)
        #expect(store.modelBaseRatePerThousand == 71.598)
    }
}

struct BudgetLinesTests {

    @Test func linesReconcileToTheAdoptedSummary() {
        // budget-2027-preliminary-lines.json: the Preliminary the Board adopted unchanged.
        #expect(BudgetLines.file?.year == 2027)
        #expect(BudgetLines.isAdopted)
        #expect(BudgetLines.adoptedYear == 2027)
    }

    @Test func generalFundDepartmentsAddUpToItsAppropriations() {
        let total = BudgetLines.departments(fundCode: "A01").reduce(0) { $0 + $1.total }
        #expect(abs(total - 71_932_070) < 1)
    }

    @Test func generalFundChangeByGroupAddsUpToTheIncrease() {
        // 71,932,070 − 69,113,159 = 2,818,911
        let groups = BudgetLines.changeByGroup(fundCode: "A01")
        #expect(abs(groups.reduce(0) { $0 + $1.change } - 2_818_911) < 1)
        let personal = groups.first { $0.group == .personalServices }?.change ?? 0
        #expect(abs(personal - 1_926_098) < 1)
    }

    @Test func departmentRecordsMoveTo2027() {
        let police = DepartmentBudgetLensData.departmentRecords.first { $0.fundCode == "A01-3120" }
        #expect(police?.budgetYear == 2027)
        #expect(police?.adoptedTotal == 23_244_090)
        #expect(police?.priorAdoptedTotal == 22_388_906)
    }

    @Test func aDayAndAMonthMatchTheWebsite() {
        // The website's department page: the 2027 adopted total over 365 days, and over 12 months.
        let police = DepartmentBudgetLensData.departmentRecords.first { $0.fundCode == "A01-3120" }
        #expect(police?.perDay.rounded() == 63_682)
        #expect(police?.perMonth.rounded() == 1_937_008)
        #expect(DepartmentBudgetRecord.days(in: 2027) == 365)
        #expect(DepartmentBudgetRecord.days(in: 2028) == 366)
    }

    @MainActor @Test func forecastStartsFromTheAdoptedBudget() {
        let model = DepartmentSpendForecastModel()
        model.loadFromBundle()
        let rows = model.forecastRows(for: 2027, nonPersonnelInflation: 0.03, assumedPersonnelShare: 0.60)
        let grounds = rows.first { $0.department.caseInsensitiveCompare("Buildings & Grounds") == .orderedSame }
        #expect(grounds?.adoptedTotal == 2_239_916)
        #expect(grounds?.start == .adopted)
        #expect(grounds?.newestAdopted == AdoptedYear(year: 2027, total: 2_368_757))
        // A department with no single budget function is called an estimate.
        #expect(rows.contains { $0.start == .estimate })
    }

    @MainActor @Test func aTotalTheReaderEntersIsNotCountedAsAdopted() {
        let key = "dept_adopted_overrides_v1", saved = UserDefaults.standard.string(forKey: key)
        defer { UserDefaults.standard.set(saved, forKey: key) }
        let model = DepartmentSpendForecastModel()
        model.loadFromBundle()
        func rows() -> [DepartmentForecastRow] { model.forecastRows(for: 2027, nonPersonnelInflation: 0.03, assumedPersonnelShare: 0.60) }
        let adopted = rows().filter { $0.start == .adopted }
        #expect(DepartmentSpendForecastModel.startsFrom(rows()).hasPrefix("\(adopted.count) of \(rows().count) departments start from their 2026 Adopted Budget."))
        guard let first = adopted.first else { Issue.record("no department starts from the adopted budget"); return }
        model.setAdoptedOverride(1_000_000, forDepartment: first.department)
        let words = DepartmentSpendForecastModel.startsFrom(rows())
        #expect(words.hasPrefix("\(adopted.count - 1) of "))
        #expect(words.contains("1 starts from a total you entered."))
    }

    @Test func ledgerReadsThe2027Supplement() {
        #expect(SupplementData.currentLines?.supplementYear == 2027)
    }

    @Test func watchListReadsThe2027Supplement() {
        // budget-supplement/current-outliers.json and history.json on the website.
        #expect(SupplementData.outliers?.budgetYear == 2027)
        #expect((SupplementData.outliers?.overBudget.count ?? 0) > 0)
        #expect(SupplementData.history?.proposalYear == 2027)
        #expect(SupplementData.history?.supplementYears?.last == 2027)
    }
}

struct ModelVsAdopted2027Tests {

    @Test func comparesTheModelWithTheAdoptedBudget() throws {
        let rows = try #require(ModelVsAdopted2027.rows)
        #expect(rows.first?.adopted.contains("$66,516,005") == true)
        // NYS retirement lines 9010 and 9015, every fund: 9,926,436 → 10,492,625.
        #expect(rows.contains { $0.label.hasPrefix("NYS retirement") && $0.adopted.contains("566,189") })
    }
}

struct PoliceContracts2027DetailTests {

    @Test func stepChangesFollowTheSchedule() {
        let top = PoliceContracts2027.pbaOfficers[6]
        let changes = PoliceContracts2027.yearlyChanges(top)
        #expect(changes.count == 4)
        #expect(changes.first?.year == 2027)
        // 159,134.43 − 152,900.66, Appendix B page 205.
        #expect(abs((changes.first?.change ?? 0) - 6_233.77) < 0.01)
    }

    @Test func k9RatesAndHandlers() {
        #expect(PoliceContracts2027.k9.rates[1] == 8_349.39)
        #expect(!PoliceContracts2027.k9Officers.isEmpty)
    }

    @Test func longevityListsTheSeniorOfficers() {
        let people = PoliceContracts2027.longevityCandidates
        #expect(!people.isEmpty)
        // Nobody is paid before January 1, 2028.
        #expect(people.allSatisfy { $0.amount(in: 2027) == nil })
        // A top-step officer with 25 years gets 8% of 165,101.98 in 2028.
        let officer = people.first { $0.title == "Police Officer" && $0.amount(in: 2028) != nil }
        #expect(abs((officer?.amount(in: 2028)?.lowerBound ?? 0) - 13_208.16) < 0.01)
    }
}

/// The app's copy of the website's /pay-and-inflation/. The figures move with each new month of prices, so these work
/// them out from the three bundled files rather than naming them.
struct PayAndInflationTests {
    private func bundled() throws -> (PayAndInflation, [PayAndInflation.Line]) {
        let data = try #require(PayAndInflation.bundled)
        return (data, data.jobLines)
    }

    @Test func bundledFilesLoadAndAddUp() throws {
        let (data, lines) = try bundled()
        #expect(data.start == 2019 && data.now == 2026 && data.since == 2009)
        for tally in [data.jobs, data.people, data.moved, data.stayed] {
            #expect(tally.less + tally.even + tally.more == tally.count)
        }
        // Every person is on one job line and one line of their own.
        #expect(lines.reduce(0) { $0 + $1.people.count } == data.personLines.count)
        #expect(data.personLines.count == data.listNow.salaries)
        #expect(data.all.jobs == data.jobs.count && data.all.jobs == data.byKind.values.reduce(0) { $0 + $1.jobs })
        #expect(data.bars.count == 14 && data.bars.map(\.change) == data.bars.map(\.change).sorted())
        // Five lines, each from nothing in 2009 to the table's figure now.
        #expect(Set(data.rises.map(\.series)).count == 5 && data.rises.filter { $0.year == 2009 }.allSatisfy { abs($0.percent) < 1e-9 })
        for point in data.rises where point.year == 2026 {
            #expect(data.growth.contains { $0.label == point.series && abs($0.long * 100 - point.percent) < 1e-9 }, "\(point.series)")
        }
        #expect(data.growth.map(\.id) == ["prices", "private", "sergeant", "officer", "civilian", "council", "supervisor"])
        // Everyone with an earlier salary is in one group, by when they were first on a list.
        #expect(data.cohorts.reduce(0) { $0 + $1.count } == data.people.count && data.cohorts.reduce(0) { $0 + $1.more } == data.people.more)
        #expect(data.cohorts.dropLast().reduce(0) { $0 + $1.count } == data.before)
        // A row with nothing to compare says why.
        #expect((lines + data.personLines + data.nextLines).allSatisfy { $0.change != nil || $0.note != nil })
    }

    @Test func payComesFromTheTownsLists() throws {
        let (data, lines) = try bundled()
        func line(_ title: String, _ step: String? = nil) throws -> PayAndInflation.Line {
            try #require(lines.first { $0.title == title && $0.step == step })
        }
        // January 3, 2019 and January 6, 2026 lists.
        let council = try line("Council member")
        #expect(council.then == 48_955 && council.pay == 50_558 && council.people.count == 4)
        let officer = try line("Police Officer", "Top step")
        #expect(officer.then == 124_727.29 && officer.pay == 152_900.66)
        let sergeant = try line("Police Sergeant")
        #expect(sergeant.then == 147_002.24 && sergeant.pay == 187_647.21)
        // Today's dollars are the earlier pay times the rise in prices, and nothing else.
        let change = try #require(officer.change)
        #expect(abs(change - (152_900.66 / (124_727.29 * data.worth(2019)) - 1)) < 1e-9)
        #expect(data.worth(2019) > 1.25 && data.worth(2026) == 1)
        // The office's salary, not what the Supervisor chose to take of it.
        #expect(data.supervisor.office == 118_919)
    }

    /// The Bureau's figure for a local area is the change over 12 months, so each quarter is followed by itself.
    @Test func privateRaisesFollowEachQuarter() throws {
        let url = try #require(Bundle.main.url(forResource: "private-pay", withExtension: "json"))
        let file = try JSONDecoder().decode(PrivatePayDocument.self, from: Data(contentsOf: url))
        let (data, lines) = try bundled()
        let latest = try #require(file.years["2026"])
        func since(_ year: Int) throws -> Double {
            var total = 0.0
            for q in latest.indices {
                var grown = 1.0
                for y in (year + 1)...2026 { grown *= 1 + (try #require(file.years[String(y)]))[q] / 100 }
                total += grown
            }
            return total / Double(latest.count)
        }
        let row = try #require(data.growth.first { $0.id == "private" })
        let recent = try since(2019), long = try since(2009)
        #expect(abs(row.recent - (recent - 1)) < 1e-9 && abs(row.long - (long - 1)) < 1e-9)
        #expect(data.privateThrough == "\(file.quarters[latest.count - 1]) 2026")
        let officer = try #require(lines.first { $0.title == "Police Officer" && $0.step == "Top step" })
        #expect(abs((officer.like ?? 0) - 124_727.29 * recent) < 0.01)
    }

    @Test func aPersonsOwnPayRunsToTheirSalaryToday() throws {
        let (data, _) = try bundled()
        for person in data.personLines where person.then != nil {
            #expect(person.own.first?.pay == person.then && person.own.first?.year == person.year, "\(person.people[0])")
            #expect(person.own.last?.pay == person.pay && person.own.last?.year == 2026, "\(person.people[0])")
            #expect(person.own.map(\.year) == person.own.map(\.year).sorted() && Set(person.own.map(\.year)).count == person.own.count, "\(person.people[0])")
        }
        // Someone hired long before 2019 starts from their own first salary, on the January 2009 list.
        let chief = try #require(data.personLines.first { $0.people == ["Frost, Edward"] })
        #expect(chief.year == 2009 && chief.startedAs != nil)
    }

    @Test func breakEvenRatesComeFromTheContracts() throws {
        let (data, lines) = try bundled()
        let civilian = lines.filter { $0.kind == .civilian && $0.then != nil }.flatMap { line in line.people.map { _ in line.pay } }.sorted()
        let middle = civilian[civilian.count / 2]
        #expect(data.middleCivilian == middle)
        // 2.5% plus $1,000, 3% plus $500, then 3.5%; and the top step's rate for 2030 in the approved schedule.
        let agreed = ((middle * 1.025 + 1_000) * 1.03 + 500) * 1.035
        #expect(abs(pow(1 + data.civilianBreakEven, 3) - agreed / middle) < 1e-9)
        #expect(abs(PayAndInflationView.policeBreakEven - 0.0383) < 0.0001)
    }

    @Test func the2027ListsAreTheDraftOnes() throws {
        let (data, _) = try bundled()
        #expect(data.next.year == 2027 && data.next.meeting == "January 5, 2027")
        #expect(data.nextLines.count == data.next.salaries && data.next.both == data.next.keepUp + data.next.less + data.next.none)
        // Agenda items X.8 and X.11: no raise for an elected office, and a top-step officer at the approved 2027 rate.
        let elected = data.nextLines.filter { $0.kind == .elected && $0.then != nil }
        #expect(!elected.isEmpty && elected.allSatisfy { $0.change == 0 })
        let officer = try #require(data.nextLines.first { $0.title == "Police Officer" && $0.step == "Top step" && $0.then == 152_900.66 })
        #expect(officer.pay == PoliceContracts2027.pbaOfficers[6].rates[1])
        // Nothing on this list is adjusted for inflation.
        #expect(data.nextLines.allSatisfy { $0.was == $0.then })
        #expect(PayAndInflation.lines(data.nextLines, matching: officer.people[0], kind: .police, side: nil).contains { $0.id == officer.id })
    }

    @Test func hourlyRatesHaveFourDecimalsAndMatchTheTowns() throws {
        let (data, _) = try bundled()
        #expect(data.hours == [35: 1_827, 40: 2_088])
        // The Water District's January 2026 list prints the rates itself: two for 40-hour weeks and one for 35.
        let printed: [(name: String, rate: String)] = [("Albee, Keith", "32.9786"), ("Keller, Daniel", "44.2317"), ("Coome, Melissa", "37.0205")]
        for (name, rate) in printed {
            let line = try #require(data.personLines.first { $0.people == [name] })
            let hourly = try #require(data.hourly(line.pay, line.week))
            #expect(String(format: "%.4f", hourly) == rate && perHour(hourly).hasSuffix(rate), "\(name)")
        }
        // No hourly rate where there are no set hours.
        #expect(data.personLines.filter { $0.kind == .elected }.allSatisfy { data.hourly($0.pay, $0.week) == nil })
        #expect(data.hourlyCount == data.personLines.filter { $0.week != nil }.count && data.hourlyRange.lowerBound > PayAndInflation.minimumWage)
    }

    @Test func everySalaryOnAPayScaleIsOnOneStep() throws {
        let (data, _) = try bundled()
        #expect(data.scales.map(\.id) == ["clerical", "administrative", "operational", "dispatch"])
        #expect(data.scales.allSatisfy { $0.ladders.allSatisfy { $0.rungs.count == 33 && $0.rungs.allSatisfy { $0.pay.count == 4 } } })
        let onScales = data.scales.flatMap(\.ladders).flatMap(\.rungs).reduce(0) { $0 + $1.people }
        #expect(onScales == data.personLines.filter { $0.kind == .civilian }.count)
        // The contract's own table: clerical group 11 starts at $55,261 in 2026, and each half step is the same size.
        let ladder = try #require(data.scales[0].ladders.first { $0.id == "11" })
        #expect(ladder.rungs[0].step == "Start" && ladder.rungs[0].pay[0].rounded() == 55_261)
        let half = ladder.rungs[1].pay[0] - ladder.rungs[0].pay[0]
        #expect(zip(ladder.rungs, ladder.rungs.dropFirst()).allSatisfy { abs($1.pay[0] - $0.pay[0] - half) < 0.02 })
        // Everyone in the two police unions is on the approved schedule.
        let police = data.policeScale.ladders.flatMap(\.rungs).reduce(0) { $0 + $1.people }
        #expect(police == data.personLines.filter { $0.kind == .police && $0.title != "Chief of Police" && $0.title != "Police Captain" }.count)
    }

    @Test func searchFindsAJobOrAName() throws {
        let (data, lines) = try bundled()
        #expect(PayAndInflation.lines(lines, matching: "receiver of", kind: nil, side: nil).map(\.title) == ["Receiver of Taxes"])
        let someone = data.personLines[40].people[0]
        #expect(PayAndInflation.lines(data.personLines, matching: someone, kind: nil, side: nil).contains { $0.people == [someone] })
        let elected = PayAndInflation.lines(lines, matching: "", kind: .elected, side: .less)
        #expect(!elected.isEmpty && elected.allSatisfy { $0.kind == .elected && ($0.change ?? 0) < -0.02 })
        #expect(PayAndInflation.lines(lines, matching: "zzzz", kind: nil, side: nil).isEmpty)
    }
}

struct PeerTitlePayTests {

    @Test func bundledFileLoads() throws {
        let doc = try #require(PeerTitlePayDocument.bundled)
        #expect(doc.points["start"] == 2022)
        #expect(doc.points["current"] == 2026)
        #expect(doc.titles.count == doc.summary.titles)
        // Every title has Riverhead's 2026 figure and at least one neighbour.
        #expect(doc.titles.allSatisfy { $0.towns["Riverhead"]?.current != nil && $0.towns.count >= 2 })
    }

    @Test func quotesTheNeighboursRecords() throws {
        let doc = try #require(PeerTitlePayDocument.bundled)
        let board = try #require(doc.titles.first { $0.title == "Town Board member" })
        // Southampton 2026 Salary Charts: Town Council (4), $84,451.
        #expect(board.towns["Southampton"]?.current?.median == 84_451)
        // Southold 2021 Preliminary Budget: Members of the Town Board (4), $37,598.
        #expect(board.towns["Southold"]?.start?.year == 2021)
        #expect(board.towns["Southold"]?.start?.median == 37_598)
    }
}
