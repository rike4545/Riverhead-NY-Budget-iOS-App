//
//  OnRecordTests.swift
//  Riverhead NY Budget AppTests
//
//  The app once listed an example capital project and an idea for charging stations
//  as "Official", added two sample projects to Efficiency Analysis under Town
//  departments' names, split a tax bill by typed-in shares, and started every tax
//  estimate at an assessed value of $450,000. These tests keep all of that out, and
//  hold what replaced it to the adopted budget, the assessment roll and the State's
//  tax-cap factors.
//

import Foundation
import Testing
@testable import Riverhead_NY_Budget_App

@MainActor
struct OnRecordTests {

    // MARK: - Projects

    @Test func copiesOfTheAppsOwnEntriesAreDroppedFromAPhone() {
        var saved = RBCivicToolkitStore.Snapshot()
        saved.capitalProjects = [
            .init(name: "Example capital project", status: .planned, budget: 1_200_000, fundingSource: "Example funding"),
            .init(name: "Town Hall EV Charging Plaza — 12-Space Concept", status: .planned,
                  notes: "Inserted by app to model a Town Hall public EV-charging concept.\n\nConcept:"),
            .init(name: "Something else on file", status: .planned),
        ]
        saved.facilities = [.init(name: "Riverhead Town Hall (example)"), .init(name: "Town Hall")]
        saved.meetingFeeds = [.init(name: "Town Board (placeholder)", url: "https://example.invalid/feed", enabled: false)]
        saved.highlights = [.init(title: "Add ‘What Changed’ highlights", detail: "", category: "Budget", year: 2026)]

        saved.removeAppMadeEntries()

        #expect(saved.capitalProjects.map(\.name) == ["Something else on file"])
        #expect(saved.facilities.map(\.name) == ["Town Hall"])
        #expect(saved.meetingFeeds.isEmpty)
        #expect(saved.highlights.isEmpty)
    }

    @Test func aNewInstallListsNoProjects() async throws {
        let store = RBCivicToolkitStore(backend: .inMemory)
        // The store fills in its starting content a moment after it opens.
        for _ in 0..<100 where store.broadbandIssues.isEmpty {
            try await Task.sleep(for: .milliseconds(100))
        }
        #expect(!store.broadbandIssues.isEmpty)
        #expect(store.capitalProjects.isEmpty)
        #expect(store.facilities.isEmpty)
        #expect(store.meetingFeeds.isEmpty)
        #expect(store.highlights.isEmpty)
    }

    @Test func efficiencyAnalysisStartsEmpty() {
        #expect(RBSixSigmaStore(backend: .inMemory).projects.isEmpty)
    }

    @Test func onlyTheAppsOwnSamplesAreTreatedAsSamples() {
        let samples = [
            RBSixSigmaProject(title: "Reduce peak electricity demand", owner: "Town Admin", department: "Facilities",
                              problemStatement: "Monthly demand peaks are driving avoidable energy charges and volatility."),
            RBSixSigmaProject(title: "Shorten permit processing cycle time", owner: "Planning", department: "Planning / Building",
                              problemStatement: "Permit cycle times are inconsistent, creating uncertainty for residents and businesses."),
        ]
        let recognized = samples.filter { $0.isAppMadeSample }
        #expect(recognized.count == samples.count)

        // A reader's own project stays, even under the same title.
        let own = RBSixSigmaProject(title: "Reduce peak electricity demand", problemStatement: "The ice rink runs all night.")
        #expect(!own.isAppMadeSample)
    }

    @Test func theCapitalProjectsScreenOpensItsThreePages() {
        #expect(RBCapitalProjectsMapView.spendingPages.map(\.path) == ["/capital-spending/", "/capital-debt/", "/town-square/"])
    }

    // MARK: - Where a tax bill goes

    @Test func aBillDividesByTheAdoptedRates() throws {
        let rates = try #require(BudgetStages.doc(2027, .adopted)?.townWide?.fundRates)
        let general = try #require(rates["A01"]?.rate)
        let highway = try #require(rates["DA1"]?.rate)
        let lighting = try #require(rates["SL1"]?.rate)

        func parts(_ source: RBPropertyTaxRateSource) -> [TownTaxReceipt.FundPart] {
            TownTaxReceipt.fundParts(for: source, general: general, highway: highway, streetLighting: lighting)
        }

        let whole = parts(.totalTownWide)
        #expect(whole.map(\.name) == ["General Fund", "Highway Fund", "Street Lighting"])
        #expect(whole.map(\.rate) == [62.71, 8.893, 0.884])
        #expect(abs(whole[0].share - 62.71 / 72.487) < 1e-6)
        #expect(abs(whole.reduce(0) { $0 + $1.share } - 1) < 1e-9)

        #expect(parts(.generalTown).map(\.share) == [1])
        #expect(parts(.generalTownAndHighway).count == 2)
        #expect(parts(.custom).isEmpty)
    }

    @Test func generalFundUsesAddUpToTheAdoptedBudget() throws {
        let uses = try #require(TownTaxReceipt.generalFundUses)
        let adopted = try #require(BudgetStages.current?.generalFund?.appropriations)

        #expect(abs(uses.reduce(0) { $0 + $1.amount } - adopted) < 1)
        #expect(abs(uses.reduce(0) { $0 + $1.share } - 1) < 1e-9)
        #expect(uses.last?.name == TownTaxReceipt.otherName)

        let named = uses.dropLast().map(\.amount)
        #expect(named == named.sorted(by: >))
        #expect(Set(uses.map(\.id)).count == uses.count)
    }

    @Test func policeAndBenefitsMatchThe2027Book() throws {
        let file = try #require(BudgetLines.file)
        guard file.year == 2027 else { return }
        let uses = TownTaxReceipt.uses(of: file.lines)
        #expect(uses.first { $0.name == "Police" }?.amount == 23_244_090)
        #expect(uses.first { $0.name.hasPrefix("Pensions") }?.amount == 23_938_646)
        #expect(uses.first { $0.name.hasPrefix("Transfers") }?.amount == 2_268_219)
    }

    // MARK: - Where the calculators start

    @Test func calculatorsStartFromTheMedianHome() {
        #expect(AssessmentRollSummary.bundled != nil)
        #expect(AssessmentRollSummary.typicalAssessed == TypicalTownTax.bundled?.assessed)
        #expect(AssessmentRollSummary.sliderRange.contains(AssessmentRollSummary.typicalAssessed))
        if AssessmentRollSummary.rollYear == 2026 {
            #expect(AssessmentRollSummary.typicalAssessed == 46_300)
        }
        #expect(Budget2027SimulatorState().sampleAssessment == AssessmentRollSummary.typicalAssessed)
    }

    @Test func theOldStartingValueIsDroppedOnce() throws {
        let suite = "OnRecordTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        defaults.set(450_000.0, forKey: SavedAssessedValue.key)
        SavedAssessedValue.dropOldStart(in: defaults)
        #expect(defaults.object(forKey: SavedAssessedValue.key) == nil)

        // Typed in afterwards, it is the reader's own and stays.
        defaults.set(450_000.0, forKey: SavedAssessedValue.key)
        SavedAssessedValue.dropOldStart(in: defaults)
        #expect(defaults.double(forKey: SavedAssessedValue.key) == 450_000)
    }

    @Test func aReadersOwnAssessedValueIsKept() throws {
        let suite = "OnRecordTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        defaults.set(52_100.0, forKey: SavedAssessedValue.key)
        SavedAssessedValue.dropOldStart(in: defaults)
        #expect(defaults.double(forKey: SavedAssessedValue.key) == 52_100)
    }

    /// The State's two factors for 2027 give the 2.79% limit in the Supervisor's letter, and
    /// the levy the Board adopted is under it.
    @Test func theTaxCapStartsFromPublishedFigures() {
        let estimate = RBPropertyTaxCapEstimate(
            priorYearLevy: RiverheadTaxCap2027.priorYearLevy,
            cpiPercent: RiverheadTaxCap2027.allowableGrowthPercent,
            taxBaseGrowthFactor: RiverheadTaxCap2027.taxBaseGrowthFactor
        )
        #expect(RiverheadTaxCap2027.priorYearLevy == 65_343_939)
        #expect(RiverheadTaxCap2027.adoptedLevy == 66_516_005)
        #expect(String(format: "%.2f", estimate.levyChangeAmount / estimate.priorYearLevy * 100) == "2.79")
        #expect(RiverheadTaxCap2027.adoptedLevy < estimate.illustrativeLevyLimit)
    }
}
