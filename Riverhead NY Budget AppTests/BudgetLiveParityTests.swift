import Foundation
import Testing
@testable import Riverhead_NY_Budget_App

struct BudgetLiveParityCatalogTests {
    @Test func routeCatalogMatchesCurrentWebNavigation() {
        #expect(BudgetLiveParityCatalog.routeCount == 115)
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/fiscal-history/"))
        #expect(BudgetLiveParityCatalog.hasUniquePaths)
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/programs/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/compare/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/general-fund/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/meetings/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/workforce-by-title/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/outliers/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/revenue/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/fund-balance-draws/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/management-compensation/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/police-crime/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/school-resource-officers/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/supervisor-promises/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/open-meetings/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/tentative-2027/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/budget-adoption/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/rvac-funding/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/records/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/preserved-land/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/tdr/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/election-map/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/donation-map/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/board-votes/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/board-attendance/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/top-earners/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/budget-flow/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/assessment/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/legal-costs/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/regional-cpf-counsel/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/grants/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/state-of-the-town/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/comprehensive-plan/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/armory/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/justice-court/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/explore/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/evidence/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/governance-accountability/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/cable-franchise/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/glossary/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/accounting-basics/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/fiscal-impact-helper/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/department-efficiency/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/supervisor-office-pay/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/communications-plan/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/downtown-parking/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/housing-vacancy/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/town-website/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/accessibility/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/weather/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/flash-flood-roads/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/spending-by-year/"))
        #expect(BudgetLiveParityCatalog.orderedRoutes.map(\.path).contains("/job-history/"))
    }

    @Test func coreBudgetRoutesAreRegisteredAsNative() {
        #expect(BudgetLiveParityCatalog.nativePaths.contains("/tax-bill/"))
        #expect(BudgetLiveParityCatalog.nativePaths.contains("/road-spending/"))
        #expect(BudgetLiveParityCatalog.nativePaths.contains("/town-history/"))
        #expect(BudgetLiveParityCatalog.nativePaths.contains("/officials/"))
        #expect(BudgetLiveParityCatalog.nativePaths.contains("/candidate-watch/"))
        #expect(BudgetLiveParityCatalog.nativePaths.contains("/tax-cap/"))
        #expect(BudgetLiveParityCatalog.nativePaths.contains("/payroll/"))
        #expect(BudgetLiveParityCatalog.nativePaths.contains("/pay-and-inflation/"))
        #expect(BudgetLiveParityCatalog.nativePaths.contains("/search/"))
        #expect(BudgetLiveParityCatalog.nativePaths.contains("/meetings/"))
        #expect(BudgetLiveParityCatalog.nativePaths.contains("/funds/"))
        #expect(BudgetLiveParityCatalog.nativePaths.contains("/programs/"))
        #expect(BudgetLiveParityCatalog.nativePaths.contains("/compare/"))
        #expect(BudgetLiveParityCatalog.nativePaths.contains("/general-fund/"))
        #expect(BudgetLiveParityCatalog.nativePaths.contains("/workforce-by-title/"))
        #expect(BudgetLiveParityCatalog.nativePaths.contains("/board-elections/"))
        #expect(BudgetLiveParityCatalog.nativePaths.contains("/outliers/"))

        // A deliberate tripwire. Adding a native route takes three edits —
        // nativePaths, a parityDestination case, and the routes table — and the
        // per-route assertions above cannot notice a path that was never added
        // to them, which is how /board-elections/ went untested. This fails on
        // the next route, which is the point: it forces the list to be updated
        // rather than quietly drifting behind the Set it is meant to mirror.
        #expect(BudgetLiveParityCatalog.nativePaths.count == 17)
    }

    /// A path can be marked native and still fall through parityDestination to
    /// the web view if the switch case was missed: three places have to be
    /// edited to add a route. This catches the half that is introspectable: a
    /// native path that is not a real route at all. The switch side is checked
    /// when the route is wired.
    @Test func everyNativePathIsADeclaredRoute() {
        let declared = Set(BudgetLiveParityCatalog.orderedRoutes.map(\.path))
        let orphans = BudgetLiveParityCatalog.nativePaths.subtracting(declared)
        #expect(orphans.isEmpty)
    }

    /// Every page but search belongs to exactly one topic, as on the website.
    /// Counted against `routeCount` rather than a second copy of the number:
    /// when the web menu grows, one tripwire should fail and tell you to look,
    /// not two telling you the same thing.
    @Test func everyRouteBelongsToATopic() {
        let inTopics = BudgetLiveTopic.allCases.map { BudgetLiveParityCatalog.routes(in: $0).count }.reduce(0, +)
        #expect(inTopics + 1 == BudgetLiveParityCatalog.routeCount)
        #expect(BudgetLiveTopic.allCases.map(\.title) == ["Taxes", "2027 budget", "Finances", "Spending", "Pay and staff", "Town Board", "Land and projects", "Elections", "Help"])
    }

    /// A list longer than five is the kind nobody reads to the end, so the menu
    /// splits it into headed sections.
    @Test func everySectionIsShortAndNamed() {
        for topic in BudgetLiveTopic.allCases {
            let sections = BudgetLiveParityCatalog.sections(in: topic)
            #expect(!sections.isEmpty)
            #expect(Set(sections.map(\.title)).count == sections.count)
            for section in sections {
                #expect((1...5).contains(section.routes.count), "\(topic.title), \(section.title)")
            }
        }
        #expect(BudgetLiveParityCatalog.orderedRoutes.allSatisfy { $0.detail.count > 20 && $0.detail.hasSuffix(".") })
    }

    @Test func searchFindsAPageByItsTitleDescriptionOrTopic() {
        func paths(_ query: String) -> [String] {
            BudgetLiveParityCatalog.pages(matching: query).flatMap(\.routes).map(\.path)
        }
        #expect(paths("paid parking") == ["/downtown-parking/"])
        #expect(paths("tax bill").contains("/tax-bill/"))
        // Every word counts, in any order, and a topic's name finds its pages.
        #expect(paths("terms officials").contains("/town-history/"))
        #expect(Set(paths("elections")).isSuperset(of: BudgetLiveParityCatalog.routes(in: .elections).map(\.path)))
        // The labels use curly apostrophes; a keyboard may not.
        #expect(paths("candidates' proposals") == paths("candidates’ proposals"))
        #expect(paths("   ").isEmpty)
        #expect(paths("zzzz").isEmpty)
    }

    @Test func programBudgetContractDecodes() throws {
        let json = #"""
        {
          "schemaVersion": 1,
          "source": {"title":"2026 Adopted Budget","detail":"Account-level detail","url":"https://example.com"},
          "payrollYear": 2025,
          "census": {
            "dataset":"ACS 2024",
            "source":{"title":"U.S. Census Bureau, ACS 5-Year Estimates","url":"https://example.invalid/acs","detail":"Five-year estimates are used below the 65,000-population threshold."},
            "population": 35000,
            "households": 14000,
            "householdsMoe": 500,
            "medianHouseholdIncome": 90000
          },
          "programs": [{
            "key":"3",
            "name":"Public Safety",
            "plain":"Police and related services.",
            "narrative":"Narrative",
            "buys":["Police"],
            "direct":30000000,
            "benefits":10000000,
            "fullCost":40000000,
            "earned":1000000,
            "net":39000000,
            "recoveryPct":2.5,
            "netPerResident":1114.28,
            "netPerHousehold":2785.71,
            "staff":150,
            "departments":[{"fund":"A01","code":"3120","name":"Police","amount":30000000}],
            "topRevenues":[{"name":"Police Fees","amount":1000000}]
          }],
          "totals": {
            "direct":30000000,"benefits":10000000,"fullCost":40000000,"earned":1000000,"net":39000000,
            "staff":150,"debtService":6000000,"contingency":0,"interfundTransfers":2000000,"townwideRevenue":50000000,
            "grandTotal":46000000,"appropriations":48000000
          },
          "perResident":{"programs":1114.28,"debtService":171.42,"everything":1285.70},
          "perHousehold":{"programs":2785.71,"debtService":428.57,"everything":3214.28,"shareOfMedianIncome":3.57},
          "reconciliation":{"computed":48000000,"appropriations":48000000,"variance":0},
          "method":[{"title":"Method","body":"Body"}],
          "notCovered":{"title":"Limits","body":"No performance measures."},
          "diagnostics":{"unmappedPayrollDepartments":[]}
        }
        """#

        let decoded = try JSONDecoder().decode(ProgramBudgetParityDocument.self, from: Data(json.utf8))
        #expect(decoded.schemaVersion == 1)
        #expect(decoded.programs.count == 1)
        #expect(decoded.programs[0].name == "Public Safety")
        #expect(decoded.reconciliation.variance == 0)
    }
}
