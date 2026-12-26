//
//  ScreenGalleryTests.swift
//  Riverhead NY Budget AppTests
//
//  Draws every screen of the app, top to bottom, in light and dark, so a person can look at all of them without tapping
//  through each one. An ordinary test run skips it. `.github/workflows/screens.yml` runs it and keeps the pictures; on a
//  Mac, name a folder to put them in:
//
//    TEST_RUNNER_SCREENS_DIR=/tmp/screens xcodebuild test -scheme "Riverhead NY Budget App" \
//      -destination "id=<simulator>" -only-testing:"Riverhead NY Budget AppTests/ScreenGalleryTests"
//
//  Add a new screen to `screens` below when the app gains one.
//

import SwiftUI
import Testing
import UIKit
@testable import Riverhead_NY_Budget_App

@MainActor
struct ScreenGalleryTests {
    private static let folder = ProcessInfo.processInfo.environment["SCREENS_DIR"]
    /// The names to draw, separated by commas, or every one.
    private static let only = ProcessInfo.processInfo.environment["SCREENS_ONLY"]?.split(separator: ",").map(String.init)

    private struct Screen {
        let name: String
        let make: @MainActor () -> AnyView
    }

    /// A screen as it is when it is pushed. A few bring their own `NavigationStack`, so they are not given another.
    private static func screen<V: View>(_ name: String, ownStack: Bool = false, @ViewBuilder _ view: @escaping @MainActor () -> V) -> Screen {
        Screen(name: name) { ownStack ? AnyView(view()) : AnyView(NavigationStack { view() }) }
    }

    private static func page(_ name: String) -> Screen {
        screen("Page-\(name)") { WebPageScreen(name) }
    }

    private static let screens: [Screen] = [
        // The five tabs
        screen("Tab1-Home") { HomeView() },
        screen("Tab2-Budget") { RiverheadBudgetHubView() },
        screen("Tab3-Civic") { CivicImprovementsHubView() },
        screen("Tab4-Tools") { CivicToolkitsHubView() },
        screen("Tab5-More") { MoreView() },
        // The Budget tab's sections
        screen("Budget-executiveSummary") { RiverheadBudgetHubView(section: .executiveSummary) },
        screen("Budget-myTaxes") { RiverheadBudgetHubView(section: .myTaxes) },
        screen("Budget-fundBalance") { RiverheadBudgetHubView(section: .fundBalance) },
        screen("Budget-capitalDebt") { RiverheadBudgetHubView(section: .capitalDebt) },
        screen("Budget-outliers") { RiverheadBudgetHubView(section: .outliers) },
        screen("Budget-employees") { RiverheadBudgetHubView(section: .employees) },
        screen("Budget-tools") { RiverheadBudgetHubView(section: .tools) },
        screen("Budget-glossary") { RiverheadBudgetHubView(section: .glossary) },
        screen("Budget-hearing") { RiverheadBudgetHubView(section: .hearing) },
        // The website's pages that are native here
        screen("Web-AllTopics") { BudgetLiveParityView() },
        screen("Web-Topic") { BudgetLiveTopicView(topic: .finances) },
        screen("Web-TaxBill") { NativeTaxBillParityView() },
        screen("Web-TaxCap") { NativeTaxCapParityView() },
        screen("Web-Payroll") { NativePayrollParityView() },
        screen("Web-RoadSpending") { NativeRoadSpendingParityView() },
        screen("Web-TownHistory") { NativeTownHistoryParityView() },
        screen("Web-Officials") { NativeOfficialsParityView() },
        screen("Web-CandidateWatch") { NativeCandidateWatchParityView() },
        screen("Web-Search") { NativeUnifiedSearchView() },
        screen("Web-Meetings") { TownBoardVotesView() },
        screen("Web-MeetingDetail") { MeetingDetailView(slug: "2026-12-15", date: "2026-12-15") },
        screen("Web-Funds") { FundDetailExplorerView() },
        screen("Web-Programs") { NativeProgramBudgetView() },
        screen("Web-Compare") { NativeBudgetCompareView() },
        screen("Web-GeneralFund") { NativeGeneralFundHistoryView() },
        screen("Web-WorkforceByTitle") { WorkforceByTitleView() },
        screen("Web-BoardElections") { NativeBoardElectionsParityView() },
        screen("Web-Outliers") { NativeOutlierWatchView() },
        // The website's pages that are drawn from its page data
        page("tax-cap"), page("capital-debt"), page("reserves"), page("credit-rating"), page("fiscal-history"), page("fund-balance-draws"),
        page("annual-report"), page("spending-reduction-2027"), page("what-changed"), page("budget-accuracy"), page("contracts"), page("buyout"),
        page("candidate-cost-benefit"), page("town-square"), page("community-preservation-fund"), page("guide"), page("sources"), page("evidence"),
        page("data-quality"), page("accessibility"), page("road-spending"), page("town-history"), page("officials"), page("candidate-watch"),
        page("board-elections"), page("tentative-2027"), page("predict-2027"), page("analytics"), page("gfoa"), page("answers"), page("accounting-basics"),
        // Budget screens
        screen("ExploreView", ownStack: true) { ExploreView() },
        screen("Budget2027ExecutiveWhiteboardView") { Budget2027ExecutiveWhiteboardView() },
        screen("Budget2027LabView") { Budget2027LabView() },
        screen("Budget2027SpendingReductionView") { Budget2027SpendingReductionView() },
        screen("BudgetSimulator2027View") { BudgetSimulator2027View() },
        screen("Proposed2027BudgetPresentationView") { Proposed2027BudgetPresentationView() },
        screen("BudgetSupplementExplorerView") { BudgetSupplementExplorerView() },
        screen("SupplementLineExplorerView") { SupplementLineExplorerView() },
        screen("BudgetAccuracyWatchlistView") { BudgetAccuracyWatchlistView() },
        screen("BudgetExplainersView") { BudgetExplainersView() },
        screen("BudgetPolicyInsightsView") { BudgetPolicyInsightsView() },
        screen("BudgetSignalsView") { BudgetSignalsView() },
        screen("SnowRemovalOverrunView") { SnowRemovalOverrunView() },
        screen("BudgetOverviewShiftView") { BudgetOverviewShiftView() },
        screen("HistoricalTabView", ownStack: true) { HistoricalTabView() },
        screen("DepartmentExpenseExplorerView") { DepartmentExpenseExplorerView() },
        screen("DepartmentSpendForecastView") { DepartmentSpendForecastView() },
        screen("RebalancedSpendingView") { RebalancedSpendingView() },
        screen("CommunityPreservationFundView") { CommunityPreservationFundView() },
        screen("FundDetailView") { FundDetailView(fund: "General Fund") },
        // Taxes, savings and debt
        screen("MyTaxesView", ownStack: true) { MyTaxesView() },
        screen("TaxImpactCalculatorView") { TaxImpactCalculatorView() },
        screen("FundBalancePoliciesView") { FundBalancePoliciesView() },
        screen("FundBalanceShiftView") { FundBalanceShiftView() },
        screen("FundBalanceTrendView") { FundBalanceTrendView() },
        screen("RiverheadFundBalanceAuditView", ownStack: true) { RiverheadFundBalanceAuditView() },
        screen("PeerReserveBenchmarkView") { PeerReserveBenchmarkView() },
        screen("ReserveFundBreakdownView") { ReserveFundBreakdownView() },
        screen("RiverheadDebtSavingsView") { RiverheadDebtSavingsView() },
        screen("OffBalanceLiabilitiesView") { OffBalanceLiabilitiesView() },
        screen("CreditRatingView") { CreditRatingView() },
        // Pay and staff
        screen("ContractImpactEstimatorView") { ContractImpactEstimatorView() },
        screen("ContractScheduleIncreaseView") { ContractScheduleIncreaseView() },
        screen("EarlyRetirementIncentiveView") { EarlyRetirementIncentiveView() },
        screen("GrossEarningsNewsdayView") { GrossEarningsNewsdayView() },
        screen("EmployeeDirectoryView") { EmployeeDirectoryView() },
        screen("WorkforceDashboardView") { WorkforceDashboardView() },
        screen("OvertimeStaffingView") { OvertimeStaffingView() },
        screen("SeparationPayView") { SeparationPayView() },
        screen("PoliceStepScheduleView") { PoliceStepScheduleView() },
        screen("PurchasingPowerView") { PurchasingPowerView() },
        screen("PeerTitlePayView") { PeerTitlePayView() },
        screen("SalaryComparisonView") { SalaryComparisonView() },
        screen("OfficialsPensionsView") { OfficialsPensionsView() },
        screen("RetirementWaiversView") { RetirementWaiversView() },
        // The Board, elections and money in them
        screen("CouncilScorecardView") { CouncilScorecardView() },
        screen("RiverheadCampaignContributionsView") { RiverheadCampaignContributionsView() },
        screen("RiverheadCommitteesView", ownStack: true) { RiverheadCommitteesView() },
        screen("BoardElectionsView") { BoardElectionsView() },
        screen("CandidateWatchView") { CandidateWatchView() },
        screen("CandidateCostBenefitView") { CandidateCostBenefitView() },
        screen("PluralityGovernanceView") { PluralityGovernanceView() },
        screen("ProcurementPolicyWatchView") { ProcurementPolicyWatchView() },
        screen("LegalDefamationAnalysisView") { LegalDefamationAnalysisView() },
        // Land and projects
        screen("RBTownSquareHubView") { RBTownSquareHubView() },
        screen("RBTownSquareQEBudgetMathView") { RBTownSquareQEBudgetMathView() },
        screen("RBTownSquareSweetheartDealAuditView") { RBTownSquareSweetheartDealAuditView() },
        screen("TownSquareBANImpactView") { TownSquareBANImpactView(accent: .inkIndigo) },
        screen("RBCapitalProjectsMapView", ownStack: true) { RBCapitalProjectsMapView() },
        screen("RoadsDashboardView") { RoadsDashboardView() },
        // Civic tools and help
        screen("StartHereView") { StartHereView() },
        screen("UniversalSearchView") { UniversalSearchView() },
        screen("SourceTrailView") { SourceTrailView() },
        screen("SavedScenariosView") { SavedScenariosView() },
        screen("BudgetScorecardView") { BudgetScorecardView() },
        screen("BudgetDiffView") { BudgetDiffView() },
        screen("ResidentActionToolkitView") { ResidentActionToolkitView() },
        screen("BudgetPDFSearchView") { BudgetPDFSearchView() },
        screen("ExportCenterView") { ExportCenterView() },
        screen("DataRefreshStatusView") { DataRefreshStatusView() },
        screen("TrustPrivacyView") { TrustPrivacyView() },
        screen("BudgetTermGlossaryView") { BudgetTermGlossaryView() },
        screen("AccessibilityChecklistView") { AccessibilityChecklistView() },
        screen("PerformanceDiagnosticsView") { PerformanceDiagnosticsView() },
        screen("SixSigmaProcessImprovementShiftView", ownStack: true) { SixSigmaProcessImprovementShiftView() },
        screen("CostOfLivingToolkitsView") { CostOfLivingToolkitsView() },
        screen("LocalNewsEconomyView") { LocalNewsEconomyView() },
        screen("DepartmentsView", ownStack: true) { DepartmentsView() },
        screen("ECode360ScrapeView") { ECode360ScrapeView() },
        screen("NewsAndEventsView") { NewsAndEventsView() },
        screen("Channel22View") { Channel22View() },
        screen("AskAIView") { AskAIView() },
        screen("ContactView") { ContactView() },
        screen("SettingsView") { SettingsView() },
        screen("AboutAppView") { AboutAppView() },
        screen("FunnySidenoteView") { FunnySidenoteView() }
    ]

    @Test(.enabled(if: folder != nil, "Set SCREENS_DIR to draw the screens."), .timeLimit(.minutes(30)))
    func drawEveryScreen() async throws {
        let out = URL(fileURLWithPath: try #require(Self.folder), isDirectory: true)
        try FileManager.default.createDirectory(at: out, withIntermediateDirectories: true)
        let scene = try #require(UIApplication.shared.connectedScenes.first { $0 is UIWindowScene } as? UIWindowScene)
        await BudgetDataBootstrapper.warmUpAsync()

        let wanted = Self.screens.filter { screen in Self.only?.contains(screen.name) ?? true }
        #expect(Set(wanted.map(\.name)).count == wanted.count, "Two screens have the same name.")
        // A few at a time: each spends most of its time waiting for its data.
        for start in stride(from: 0, to: wanted.count, by: 5) {
            await withTaskGroup(of: Void.self) { group in
                for screen in wanted[start..<min(start + 5, wanted.count)] {
                    group.addTask { @MainActor in await Self.draw(screen, in: scene, to: out) }
                }
            }
        }
    }

    /// Draws one screen, light and then dark, as tall as everything on it.
    private static func draw(_ screen: Screen, in scene: UIWindowScene, to out: URL) async {
        let budget = RBBudgetStore()
        budget.refreshFromLoadedData()
        let host = UIHostingController(rootView: AnyView(
            screen.make().environment(budget).environmentObject(RBCivicToolkitStore()).environmentObject(RBSixSigmaStore())
                .tint(RiverheadTheme.accent)
        ))
        let window = UIWindow(windowScene: scene)
        window.frame = CGRect(x: 0, y: 0, width: 402, height: 874)
        window.overrideUserInterfaceStyle = .light
        window.rootViewController = host
        window.isHidden = false
        try? await Task.sleep(for: .seconds(4))

        for _ in 0..<5 { // what a longer window shows can be longer still
            let height = min(max(874, contentHeight(of: host.view)), 7000)
            if window.frame.height == height { break }
            window.frame.size.height = height
            host.view.setNeedsLayout()
            host.view.layoutIfNeeded()
            try? await Task.sleep(for: .milliseconds(500))
        }
        for (style, suffix) in [(UIUserInterfaceStyle.light, "light"), (.dark, "dark")] {
            window.overrideUserInterfaceStyle = style
            try? await Task.sleep(for: .milliseconds(500))
            let (picture, way) = Self.picture(of: host.view)
            print("PICTURE \(screen.name)-\(suffix) \(Int(host.view.bounds.height)) \(way)")
            try? picture.jpegData(compressionQuality: 0.82)?.write(to: out.appendingPathComponent("\(screen.name)-\(suffix).jpg"))
        }
        window.isHidden = true
        window.rootViewController = nil
    }

    /// The view as a picture. The system's own snapshot is the truest, and it comes out blank for a view much taller than the
    /// screen, so a tall one is taken a screenful at a time, and what is still blank is drawn from its layers.
    private static func picture(of view: UIView) -> (UIImage, String) {
        let bounds = view.bounds, format = UIGraphicsImageRendererFormat()
        format.scale = 2
        format.opaque = true
        let whole = UIGraphicsImageRenderer(bounds: bounds, format: format).image { _ in
            view.drawHierarchy(in: bounds, afterScreenUpdates: true)
        }
        if !isBlank(whole) { return (whole, "snapshot") }
        let layers = UIGraphicsImageRenderer(bounds: bounds, format: format).image { drawing in
            view.layer.render(in: drawing.cgContext)
        }
        return (layers, isBlank(layers) ? "blank" : "layers")
    }

    /// Whether a picture is all one colour.
    private static func isBlank(_ image: UIImage) -> Bool {
        let side = 24
        var pixels = [UInt8](repeating: 0, count: side * side)
        guard let picture = image.cgImage,
              let small = CGContext(data: &pixels, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return true }
        small.draw(picture, in: CGRect(x: 0, y: 0, width: side, height: side))
        return (pixels.max() ?? 0) - (pixels.min() ?? 0) < 3
    }

    /// How tall the screen's own scrolling content is, with the bars above and below it.
    private static func contentHeight(of view: UIView) -> CGFloat {
        var tallest: CGFloat = 0
        func look(_ v: UIView) {
            if let scroll = v as? UIScrollView, scroll.bounds.width > 300, scroll.contentSize.width <= scroll.bounds.width + 1 {
                let top = scroll.convert(scroll.bounds.origin, to: view).y
                let below = view.bounds.height - top - scroll.bounds.height
                tallest = max(tallest, top + scroll.contentSize.height + scroll.adjustedContentInset.top + scroll.adjustedContentInset.bottom + max(0, below))
            }
            v.subviews.forEach(look)
        }
        look(view)
        return tallest.rounded(.up)
    }
}
