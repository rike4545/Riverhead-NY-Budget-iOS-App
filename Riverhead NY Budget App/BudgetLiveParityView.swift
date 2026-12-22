//
//  BudgetLiveParityView.swift
//  Riverhead NY Budget App
//
//  Mirrors every user-facing route in Riverhead Budget Live's current SiteNav.
//  The live web implementation remains the parity fallback so newly-added web
//  tools stay usable while route-by-route native SwiftUI parity continues.
//

import SwiftUI

struct BudgetLiveRoute: Identifiable, Hashable, Sendable {
    let title: String
    let path: String
    let systemImage: String
    let detail: String

    var id: String { path }

    var url: URL {
        URL(string: "https://rike4545.github.io/Riverhead-NY-Budget-Web-App\(path)")!
    }
}

enum BudgetLiveRouteGroup: String, CaseIterable, Identifiable, Sendable {
    case startHere = "Start Here"
    case explore = "Explore"
    case government = "Government"
    case research = "2027 & Analysis"
    case evidence = "Evidence"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .startHere: "rectangle.grid.2x2.fill"
        case .explore: "chart.bar.xaxis"
        case .government: "building.columns.fill"
        case .research: "magnifyingglass.circle.fill"
        case .evidence: "checkmark.seal.fill"
        }
    }
}

enum BudgetLiveParityCatalog {
    /// Routes that now open a native SwiftUI implementation from this parity hub.
    /// All other routes continue to use the live web fallback.
    static let nativePaths: Set<String> = [
        "/tax-bill/",
        "/payroll/",
        "/road-spending/",
        "/town-history/",
        "/officials/",
        "/candidate-watch/",
        "/tax-cap/",
        "/search/",
        "/meetings/",
        "/funds/",
        "/programs/",
        "/compare/",
        "/general-fund/",
        "/workforce-by-title/",
        "/board-elections/",
        "/outliers/"
    ]

    static let routes: [BudgetLiveRouteGroup: [BudgetLiveRoute]] = [
        .startHere: [
            .init(title: "My Taxes", path: "/tax-bill/", systemImage: "house.and.flag.fill", detail: "Estimate a property tax bill from assessed value."),
            .init(title: "Payroll", path: "/payroll/", systemImage: "person.text.rectangle.fill", detail: "Explore employee earnings, salary comparisons, and payroll history."),
            .init(title: "Top Earners and Overtime", path: "/top-earners/", systemImage: "chart.bar.xaxis", detail: "How many people the Town paid $100,000 and $200,000 or more, how Riverhead compares with Newsday’s 2025 count of Long Island’s towns and cities, and what makes up its police pay, the region’s highest on average."),
            .init(title: "Board Votes", path: "/meetings/", systemImage: "checklist.checked", detail: "Review Town Board votes resolution by resolution."),
            .init(title: "Search", path: "/search/", systemImage: "magnifyingglass", detail: "Search the unified public-record index.")
        ],
        .explore: [
            .init(title: "Where Your Levy Goes", path: "/taxpayer-impact/", systemImage: "dollarsign.arrow.circlepath", detail: "See how the property-tax levy is allocated."),
            .init(title: "What Changed", path: "/what-changed/", systemImage: "arrow.left.arrow.right", detail: "Review the biggest changes in the current budget."),
            .init(title: "Financial Health", path: "/analytics/", systemImage: "waveform.path.ecg", detail: "Explore financial-health indicators and trends."),
            .init(title: "Fiscal History", path: "/fiscal-history/", systemImage: "clock.arrow.circlepath", detail: "The General Fund budget plan since 2007, recent actual revenues and spending, and the latest debt balance."),
            .init(title: "Budget Overview", path: "/funds/", systemImage: "building.columns", detail: "Drill into funds, departments, categories, and account lines."),
            .init(title: "Program Budget", path: "/programs/", systemImage: "square.grid.3x3.fill", detail: "Explore spending by program and service area."),
            .init(title: "Budget Compare", path: "/compare/", systemImage: "chart.bar.doc.horizontal", detail: "Compare adopted fund appropriations across 2020–2026."),
            .init(title: "General Fund", path: "/general-fund/", systemImage: "chart.line.uptrend.xyaxis", detail: "Review the long-run General Fund history."),
            .init(title: "Where Revenue Comes From", path: "/revenue/", systemImage: "arrow.down.left.circle.fill", detail: "Explore the revenue sources that support each fund and service."),
            .init(title: "Grants", path: "/grants/", systemImage: "gift.circle.fill", detail: "See grants and State and federal aid received since 2018, with each award and the Town’s share."),
            .init(title: "Annual Report", path: "/annual-report/", systemImage: "doc.text.magnifyingglass", detail: "Explore the Town's annual financial report in searchable form."),
            .init(title: "Tax Cap", path: "/tax-cap/", systemImage: "percent", detail: "Understand the New York property-tax cap and Riverhead history."),
            .init(title: "Reserves & Fund Balance", path: "/reserves/", systemImage: "banknote.fill", detail: "Review reserve policy, fund balance, draw-down modeling, and peers."),
            .init(title: "Where the Surplus Went", path: "/fund-balance-draws/", systemImage: "arrow.down.right.circle.fill", detail: "Track adopted uses of fund balance and the effect on reserves."),
            .init(title: "Ambulance Funding", path: "/rvac-funding/", systemImage: "staroflife.fill", detail: "See how the Ambulance District budget funds the Riverhead Volunteer Ambulance Corps, line by line."),
            .init(title: "Budget Changes, Live", path: "/budget-changes/", systemImage: "arrow.triangle.2.circlepath", detail: "Track every budget change the Town Board has passed this year."),
            .init(title: "Budget Reconciliation", path: "/budget-reconciliation/", systemImage: "checklist", detail: "The 2026 adopted budget beside the amended budget, fund by fund, with the resolutions that may need a second look."),
            .init(title: "Capital & Debt", path: "/capital-debt/", systemImage: "building.2.crop.circle", detail: "Review debt, amortization, BANs, bonds, and financing scenarios."),
            .init(title: "Town Square", path: "/town-square/", systemImage: "building.2.fill", detail: "Review the Town Square project, financing, and source record."),
            .init(title: "IDA Tax Breaks", path: "/ida/", systemImage: "building.columns", detail: "What the Riverhead Industrial Development Agency's projects were spared in taxes, paid back in PILOTs and reported in jobs."),
            .init(title: "New Justice Court at 200 Howell", path: "/justice-court/", systemImage: "building.columns.fill", detail: "Follow the plan to turn the former Town Hall into the Justice Court, its $6.5 million bond, and the grants that could help."),
            .init(title: "Road Spending", path: "/road-spending/", systemImage: "road.lanes", detail: "Explore road and highway spending context."),
            .init(title: "Community Preservation Fund", path: "/community-preservation-fund/", systemImage: "leaf.fill", detail: "Review CPF revenues, obligations, and policy context."),
            .init(title: "Community Housing Plan", path: "/housing-plan/", systemImage: "house.lodge.fill", detail: "Explore the Town's community housing plan and fiscal context."),
            .init(title: "Community", path: "/community/", systemImage: "person.3.fill", detail: "See population, assessment, tax-base, and community context."),
            .init(title: "Preserved Land", path: "/preserved-land/", systemImage: "leaf.fill", detail: "Map every preserved farm parcel by who holds the development rights and when."),
            .init(title: "Transfer of Development Rights", path: "/tdr/", systemImage: "arrow.left.arrow.right.square.fill", detail: "See how farmland credits buy extra building room, what a credit costs, and the Walmart expansion."),
            .init(title: "Comprehensive Plan Tracker", path: "/comprehensive-plan/", systemImage: "map.circle.fill", detail: "See which 2024 Comprehensive Plan recommendations the Town Board has adopted and which show no action."),
            .init(title: "2003 and 2024 Plans Compared", path: "/comprehensive-plans/", systemImage: "doc.on.doc", detail: "The 2003 Comprehensive Plan beside the 2024 update, subject by subject, in each plan's own words."),
            .init(title: "EPCAL", path: "/epcal/", systemImage: "airplane", detail: "Where the failed sale of the Town's Calverton land and the lawsuit stand, what the land earns and costs, and what to weigh next."),
            .init(title: "Downtown Pattern Book", path: "/pattern-book/", systemImage: "building.2", detail: "The 2021 downtown design guide, why it was never written into the zoning code, and why doing that now may be a hard sell."),
            .init(title: "Train Station Project", path: "/train-station/", systemImage: "tram.fill", detail: "The Town's parking lot across from the train station: what has been tried since 1997, where the 2026 request for developers stands, and what to ask before a deal is signed."),
            .init(title: "Downtown Arts District", path: "/arts-district/", systemImage: "paintpalette", detail: "The 1997 arts overlay downtown, the 2003 plan to widen it, options for doing so, and why the arts matter for community life."),
            .init(title: "Energy Bills and Albany", path: "/energy-bills/", systemImage: "bolt.fill", detail: "What the State Comptroller found about rising utility bills, what it means for LIPA and National Grid customers, and what the Legislature could do."),
            .init(title: "The Former Armory and the YMCA", path: "/armory/", systemImage: "shield.lefthalf.filled", detail: "The State law signed in December 2026 that lets the Town lease the former armory to the YMCA, and the Town's letter of intent.")
        ],
        .government: [
            .init(title: "Resident Answers", path: "/answers/", systemImage: "questionmark.bubble.fill", detail: "Plain-language answers to common resident questions."),
            .init(title: "Organization Chart", path: "/workforce-by-title/#organization", systemImage: "chart.bar.doc.horizontal.fill", detail: "See the municipal organization chart."),
            .init(title: "Workforce by Title", path: "/workforce-by-title/", systemImage: "person.3.sequence.fill", detail: "Explore the municipal workforce grouped by job title."),
            .init(title: "Officials & Pensions", path: "/officials/", systemImage: "person.crop.rectangle.stack.fill", detail: "Review elected and appointed officials with pension context."),
            .init(title: "Management Pay", path: "/management-compensation/", systemImage: "person.crop.rectangle.badge.plus", detail: "Review management compensation and multi-year salary history."),
            .init(title: "Supervisor's Office Pay Compared", path: "/supervisor-office-pay/", systemImage: "person.2.fill", detail: "Compare the 2026 salaries of the Supervisor's office roles with Southampton, Southold, Smithtown and Huntington."),
            .init(title: "Fringe Benefits", path: "/fringe-benefits/", systemImage: "gift.fill", detail: "Review the Town-paid deferred comp, annuity, and life insurance allowance."),
            .init(title: "2026 Buyout", path: "/buyout/", systemImage: "person.badge.minus", detail: "Review the early-retirement incentive and realistic savings cases."),
            .init(title: "Police Spending & Crime", path: "/police-crime/", systemImage: "shield.lefthalf.filled", detail: "Compare police spending with reported crime trends and source limitations."),
            .init(title: "School Resource Officers", path: "/school-resource-officers/", systemImage: "building.columns.circle.fill", detail: "Review school-resource-officer costs, agreements, and fiscal context."),
            .init(title: "Supervisors & Council History", path: "/town-history/", systemImage: "clock.arrow.circlepath", detail: "Review Riverhead's supervisor and council history."),
            .init(title: "Board Elections", path: "/board-elections/", systemImage: "checkmark.rectangle.stack.fill", detail: "Explore Town Board election history and context."),
            .init(title: "Running for Town Office", path: "/run-for-office/", systemImage: "signature", detail: "Who can run, the seven Town seats on the November 2027 ballot, how many petition signatures are needed, and the steps and dates."),
            .init(title: "Election Map", path: "/election-map/", systemImage: "map.fill", detail: "Compare candidates and years district by district across Riverhead’s 22 election districts."),
            .init(title: "Campaign Finance", path: "/campaign-finance/", systemImage: "dollarsign.circle.fill", detail: "Load current NYS campaign-finance filings and donor context."),
            .init(title: "Donation Map", path: "/donation-map/", systemImage: "mappin.and.ellipse", detail: "See where each committee’s itemized contributions came from, by ZIP code."),
            .init(title: "Board Votes", path: "/board-votes/", systemImage: "hand.raised.fill", detail: "See how each Town Board member voted when the Board split, and who votes with whom."),
            .init(title: "Board Attendance", path: "/board-attendance/", systemImage: "person.crop.circle.badge.xmark", detail: "How many Town Board meetings and votes each member has missed since January 2025, and what an absence changes."),
            .init(title: "Candidate Watch", path: "/candidate-watch/", systemImage: "eye.fill", detail: "Review current candidate information and sourced claims."),
            .init(title: "Candidate Proposals", path: "/candidate-cost-benefit/", systemImage: "scale.3d", detail: "Review candidate proposals through a cost-benefit lens."),
            .init(title: "Supervisor’s Promises", path: "/supervisor-promises/", systemImage: "checkmark.bubble.fill", detail: "Track documented promises against sourced actions and outcomes."),
            .init(title: "State of the Town Addresses", path: "/state-of-the-town/", systemImage: "megaphone.fill", detail: "See what each Supervisor said in inaugural and State of the Town addresses, and what the law requires."),
            .init(title: "Open Meetings Law", path: "/open-meetings/", systemImage: "person.2.wave.2.fill", detail: "Review New York Open Meetings Law guidance and Riverhead meeting context.")
        ],
        .research: [
            .init(title: "The 2027 Budget", path: "/tentative-2027/", systemImage: "doc.text.fill", detail: "The Town's 2027 budget, from the Tentative and Preliminary to the budget the Board adopted on November 17, 2026."),
            .init(title: "Contracts & Bids", path: "/contracts/", systemImage: "doc.on.doc.fill", detail: "Review bid awards, extensions, purchases, change orders, and service agreements with their vendors."),
            .init(title: "Optimum Cable Franchise and Verizon", path: "/cable-franchise/", systemImage: "tv.fill", detail: "See the 2016 Optimum franchise terms, the fees the Town receives, when it is due for renewal, and whether Verizon could compete."),
            .init(title: "Budget Flow", path: "/budget-flow/", systemImage: "arrow.triangle.branch", detail: "Follow the 2027 adopted budget from revenue, through the funds, to spending."),
            .init(title: "Assessment Roll", path: "/assessment/", systemImage: "house.fill", detail: "Graph the 2026 assessment rolls: market value by property class, exemptions and home values."),
            .init(title: "Legal Costs", path: "/legal-costs/", systemImage: "briefcase.fill", detail: "Review the Town’s legal spending by account and year."),
            .init(title: "Regional CPF Counsel", path: "/regional-cpf-counsel/", systemImage: "person.fill.checkmark", detail: "Review the regional Community Preservation Fund attorney the 2024 state law requires."),
            .init(title: "Start Here", path: "/guide/", systemImage: "signpost.right.and.left.fill", detail: "A guided entry point to the platform and its sources."),
            .init(title: "Glossary of Terms", path: "/glossary/", systemImage: "character.book.closed.fill", detail: "Look up plain-English definitions of 91 budget, tax, accounting, debt, pay and Town Board terms."),
            .init(title: "How the Town's Books Work", path: "/accounting-basics/", systemImage: "book.closed.fill", detail: "Learn how funds, the bases of accounting and the five tiers of fund balance work, using the Town's own audit."),
            .init(title: "Fiscal Impact Statement Helper", path: "/fiscal-impact-helper/", systemImage: "doc.text.fill", detail: "For Town staff: pick a department and up to ten journal entries, reconcile them, and print the Fiscal Impact Statement."),
            .init(title: "Resolution Builder", path: "/resolution-builder/", systemImage: "doc.richtext", detail: "For Town staff: draft a Town Board resolution in the Town's layout, with WHEREAS and RESOLVED clauses, a budget table, checks and a printable copy."),
            .init(title: "Guided Tour", path: "/explore/", systemImage: "map.fill", detail: "Take a plain-English tour of where the Town's money comes from, where it goes, and who decides."),
            .init(title: "2027 Prediction", path: "/predict-2027/", systemImage: "chart.line.uptrend.xyaxis.circle.fill", detail: "This site's September model beside the Tentative, Preliminary and adopted 2027 budget."),
            .init(title: "2027 Budget Amendments", path: "/budget-amendments-2027/", systemImage: "doc.badge.plus", detail: "Review the amendments to the 2027 budget as they are recorded."),
            .init(title: "Tax-Cap Letter, Checked", path: "/tax-cap-letter/", systemImage: "envelope.open.fill", detail: "Check the Suffolk supervisors' tax-cap letter against Riverhead's record."),
            .init(title: "Brookhaven’s 2027 Tentative", path: "/brookhaven-2027/", systemImage: "map.fill", detail: "Set Brookhaven's 2027 Tentative beside Riverhead's."),
            .init(title: "Southold’s 2027 Tentative", path: "/southold-2027/", systemImage: "mappin.and.ellipse", detail: "Set Southold's 2027 Tentative beside Riverhead's."),
            .init(title: "How Budgets Get Adopted", path: "/budget-adoption/", systemImage: "arrow.triangle.branch", detail: "Review how tentative, preliminary, and adopted budgets change through the process."),
            .init(title: "Scenario Lab", path: "/scenarios/", systemImage: "slider.horizontal.3", detail: "Model alternative fiscal assumptions and tradeoffs."),
            .init(title: "2027 Spending Reduction", path: "/spending-reduction-2027/", systemImage: "scissors.circle.fill", detail: "Review sourced recurring spending-reduction candidates."),
            .init(title: "Zero or 1% for 2027", path: "/zero-percent-2027/", systemImage: "0.circle.fill", detail: "Explore what holding 2027 levy growth to zero or one percent would take."),
            .init(title: "Credit Rating", path: "/credit-rating/", systemImage: "seal.fill", detail: "Review the Town's credit rating and debt-capacity context."),
            .init(title: "Outlier Watch", path: "/outliers/", systemImage: "exclamationmark.triangle.fill", detail: "Flag large year-over-year fund swings worth a closer look."),
            .init(title: "Department Efficiency", path: "/department-efficiency/", systemImage: "speedometer", detail: "Compare departments on spending, growth and budget accuracy, see lines to review, and print survey kits."),
            .init(title: "Budget Accuracy", path: "/budget-accuracy/", systemImage: "scope", detail: "Compare budget assumptions with subsequent financial results."),
            .init(title: "Fiscal Impact", path: "/fiscal-impact/", systemImage: "doc.badge.gearshape.fill", detail: "Read Town Board fiscal-impact statements in resident-friendly form.")
        ],
        .evidence: [
            .init(title: "Source Library", path: "/sources/", systemImage: "books.vertical.fill", detail: "Open the source trail behind the platform's figures."),
            .init(title: "How to Check a Figure", path: "/evidence/", systemImage: "magnifyingglass.circle.fill", detail: "See how the site labels and sources its figures, and trace a number to its record."),
            .init(title: "Records the Town Has Not Published", path: "/records/", systemImage: "tray.and.arrow.up.fill", detail: "Request records the Town has not published under the Freedom of Information Law, and track the response deadlines."),
            .init(title: "Downloads", path: "/downloads/", systemImage: "arrow.down.doc.fill", detail: "Download published datasets for independent analysis."),
            .init(title: "Data Quality & Freshness", path: "/data-quality/", systemImage: "checkmark.circle.badge.questionmark", detail: "Review refresh dates, data limitations, and quality checks."),
            .init(title: "Standards (GFOA)", path: "/gfoa/", systemImage: "checkmark.seal.fill", detail: "Compare Riverhead's budget presentation with GFOA standards."),
            .init(title: "Following How the Town Is Governed", path: "/governance-accountability/", systemImage: "person.3.sequence.fill", detail: "Follow the decisions, public costs, services and results residents can check."),
            .init(title: "Election Law Case", path: "/election-law-case/", systemImage: "scroll.fill", detail: "Review the sourced election-law case material."),
            .init(title: "Officials on Social Media", path: "/official-social-media/", systemImage: "bubble.left.and.bubble.right.fill", detail: "Review public-official social-media accountability context."),
            .init(title: "Know Your Rights (ICE)", path: "/know-your-rights/", systemImage: "person.badge.shield.checkmark.fill", detail: "Open the platform's sourced know-your-rights reference.")
        ]
    ]

    static let orderedRoutes: [BudgetLiveRoute] = BudgetLiveRouteGroup.allCases.flatMap { routes[$0, default: []] }
    static let routeCount = orderedRoutes.count

    static var hasUniquePaths: Bool {
        Set(orderedRoutes.map(\.path)).count == orderedRoutes.count
    }

    static func isNative(_ route: BudgetLiveRoute) -> Bool {
        nativePaths.contains(route.path)
    }
}

@MainActor
struct BudgetLiveParityView: View {
    @State private var searchText = ""

    private var normalizedSearch: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func visibleRoutes(in group: BudgetLiveRouteGroup) -> [BudgetLiveRoute] {
        let routes = BudgetLiveParityCatalog.routes[group, default: []]
        guard !normalizedSearch.isEmpty else { return routes }

        return routes.filter {
            $0.title.localizedCaseInsensitiveContains(normalizedSearch)
            || $0.detail.localizedCaseInsensitiveContains(normalizedSearch)
            || $0.path.localizedCaseInsensitiveContains(normalizedSearch)
        }
    }

    var body: some View {
        List {
            ForEach(BudgetLiveRouteGroup.allCases) { group in
                let groupRoutes = visibleRoutes(in: group)
                if !groupRoutes.isEmpty {
                    Section {
                        ForEach(groupRoutes) { route in
                            NavigationLink {
                                parityDestination(for: route)
                            } label: {
                                BudgetLiveParityRouteRow(route: route)
                            }
                        }
                    } header: {
                        Label(group.rawValue, systemImage: group.systemImage)
                    }
                }
            }

            if !normalizedSearch.isEmpty
                && BudgetLiveRouteGroup.allCases.allSatisfy({ visibleRoutes(in: $0).isEmpty }) {
                ContentUnavailableView.search(text: normalizedSearch)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("All Budget Topics")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $searchText, prompt: "Search budget and civic topics")
    }

    @ViewBuilder
    private func parityDestination(for route: BudgetLiveRoute) -> some View {
        switch route.path {
        case "/tax-bill/":
            NativeTaxBillParityView()
        case "/road-spending/":
            NativeRoadSpendingParityView()
        case "/town-history/":
            NativeTownHistoryParityView()
        case "/officials/":
            NativeOfficialsParityView()
        case "/candidate-watch/":
            NativeCandidateWatchParityView()
        case "/tax-cap/":
            NativeTaxCapParityView()
        case "/payroll/":
            NativePayrollParityView()
        case "/search/":
            NativeUnifiedSearchView()
        case "/meetings/":
            TownBoardVotesView()
        case "/funds/":
            FundDetailExplorerView()
        case "/programs/":
            NativeProgramBudgetView()
        case "/compare/":
            NativeBudgetCompareView()
        case "/general-fund/":
            NativeGeneralFundHistoryView()
        case "/workforce-by-title/":
            WorkforceByTitleView()
        case "/board-elections/":
            NativeBoardElectionsParityView()
        case "/outliers/":
            NativeOutlierWatchView()
        default:
            WebContentView(url: route.url, title: route.title)
        }
    }
}

private struct BudgetLiveParityRouteRow: View {
    let route: BudgetLiveRoute

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: route.systemImage)
                .font(.body.weight(.semibold))
                .foregroundStyle(RiverheadTheme.accent)
                .frame(width: 26, height: 26)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 6) {
                    Text(route.title)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(RiverheadTheme.textPrimary)

                    if BudgetLiveParityCatalog.isNative(route) {
                        Text("NATIVE")
                            .font(.system(.caption2, design: .rounded, weight: .bold))
                            .foregroundStyle(RiverheadTheme.brandTeal)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(RiverheadTheme.brandTeal.opacity(0.10), in: Capsule())
                    }
                }

                Text(route.detail)
                    .font(.caption)
                    .foregroundStyle(RiverheadTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 3)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(route.title)
        .accessibilityValue(route.detail)
        .accessibilityHint(
            BudgetLiveParityCatalog.isNative(route)
            ? "Opens the native iOS implementation."
            : "Opens the live Riverhead Budget Live feature inside the app."
        )
    }
}

#Preview {
    NavigationStack {
        BudgetLiveParityView()
            .environment(RBBudgetStore())
    }
}
