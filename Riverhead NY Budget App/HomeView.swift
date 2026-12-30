//
//  HomeView.swift
//  Riverhead NY Budget App
//
//  The home screen, laid out as the website's home page is: the Town itself and
//  a search, the Town tax and Town Hall cards, then the nine topics in their
//  colours. The app's own tools and the Town's services follow, each list in
//  one card.
//

import SwiftUI

@MainActor
struct HomeView: View {
    @Environment(\.openURL) private var openURL
    @Environment(RBBudgetStore.self) private var store
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    // The tab bar keeps its selection here (MainTabView). Writing to it moves the
    // reader to that tab instead of pushing a second copy of it inside Home.
    @AppStorage("Riverhead.selectedTab") private var selectedTabRaw: String = "home"
    private var isPadLayout: Bool { horizontalSizeClass == .regular }

    // MARK: - External URLs

    private let townWebsiteURL = URL(string: "https://www.townofriverheadny.gov/")!

    // Channel 22 – Live Streams & Video Archives (correct URL)
    private let channel22URL = URL(
        string: "https://www.townofriverheadny.gov/462/Channel-22---Live-Streams-and-Video-Arch"
    )!

    private let codeEnforcementURL = URL(
        string: "https://www.townofriverheadny.gov/FormCenter/Code-Enforcement-10/Online-Code-Enforcement-Violation-Compla-53"
    )!

    private let preservedLandURL = URL(
        string: "https://rike4545.github.io/Riverhead-NY-Budget-Web-App/preserved-land/"
    )!

    /// The typical home's Town tax at the newest adopted rates (HomeNowCards.swift),
    /// from the bundled budget stages and assessment roll; nil if either is missing.
    private var typicalTax: TypicalTownTax? { TypicalTownTax.bundled }

    // MARK: - Body

    var body: some View {
        ScrollView {
            if isPadLayout {
                VStack(spacing: 24) {
                    hero
                    dataStatusBanner

                    HStack(alignment: .top, spacing: 16) {
                        nowCards
                    }

                    topicsSection

                    HStack(alignment: .top, spacing: 20) {
                        VStack(spacing: 24) {
                            goalsSection
                            moreToolsSection
                            NativeAdCard(slot: "Home")
                        }
                        .frame(maxWidth: .infinity, alignment: .top)

                        VStack(spacing: 24) {
                            servicesSection
                            resourcesSection
                            disclaimerSection
                        }
                        .frame(maxWidth: .infinity, alignment: .top)
                    }
                }
                .frame(maxWidth: 1120)
                .padding(24)
                .frame(maxWidth: .infinity)
            } else {
                VStack(spacing: 24) {
                    hero
                    dataStatusBanner
                    VStack(spacing: 14) {
                        nowCards
                    }
                    topicsSection
                    goalsSection
                    moreToolsSection
                    NativeAdCard(slot: "Home")
                    servicesSection
                    resourcesSection
                    disclaimerSection
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 20)
            }
        }
        .background(RiverheadTheme.Surface.page.ignoresSafeArea())
        .claimsNativeAd("Home")
    }

    // MARK: - Hero

    private var hero: some View {
        Group {
            if isPadLayout {
                HStack(alignment: .center, spacing: 32) {
                    heroText
                    heroMap
                        .frame(maxWidth: 460)
                }
            } else {
                VStack(alignment: .leading, spacing: 18) {
                    heroText
                    heroMap
                }
            }
        }
        .padding(isPadLayout ? 28 : 20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RiverheadTheme.headerFill,
            in: RoundedRectangle(cornerRadius: RiverheadTheme.Radius.hero, style: .continuous)
        )
    }

    private var heroText: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Riverhead’s Town budget, from the Town’s own records")
                .font(.title.weight(.bold))
                .foregroundStyle(.white)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)

            Text("An unofficial guide for residents, not a Town app. Check anything important at townofriverheadny.gov.")
                .font(.subheadline)
                .foregroundStyle(HeroInk.text)
                .fixedSize(horizontal: false, vertical: true)

            NavigationLink {
                NativeUnifiedSearchView()
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "magnifyingglass")
                        .accessibilityHidden(true)
                    Text("Search budget, pay or votes")
                    Spacer(minLength: 0)
                }
                .font(.body)
                .foregroundStyle(RiverheadTheme.textSecondary)
                .padding(.horizontal, 14)
                .frame(minHeight: 48)
                .background(
                    RiverheadTheme.Surface.card,
                    in: RoundedRectangle(cornerRadius: RiverheadTheme.Radius.control, style: .continuous)
                )
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Search the records")
            .padding(.top, 4)
        }
    }

    private var heroMap: some View {
        VStack(alignment: .leading, spacing: 8) {
            TownMap()

            NavigationLink {
                WebContentView(url: preservedLandURL, title: "Preserved land")
            } label: {
                HStack(spacing: 4) {
                    Text("The green is preserved farmland")
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.bold))
                        .accessibilityHidden(true)
                }
                .font(.footnote.weight(.semibold))
                .foregroundStyle(HeroInk.farmland)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Opens the map of preserved farmland.")
        }
    }

    // MARK: - Data status (only while the budget data isn't ready)

    @ViewBuilder
    private var dataStatusBanner: some View {
        if store.documents.isEmpty {
            statusLine(
                "Budget data is still loading. Charts and numbers will appear shortly.",
                systemImage: "exclamationmark.triangle.fill",
                tint: .inkOrange
            )
        } else if store.funds.isEmpty {
            statusLine(
                "Fund details are loading in the background. Charts will update by themselves.",
                systemImage: "clock.badge",
                tint: RiverheadTheme.accent
            )
        }
    }

    private func statusLine(_ text: String, systemImage: String, tint: Color) -> some View {
        HStack(spacing: 10) {
            Image(systemName: systemImage)
                .foregroundStyle(tint)
                .accessibilityHidden(true)
            Text(text)
                .font(.footnote)
                .foregroundStyle(RiverheadTheme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .riverheadCard(padding: RiverheadTheme.CardPadding.compact, radius: RiverheadTheme.Radius.control, tint: tint)
    }

    // MARK: - Now

    /// As the website's home page opens: the Town tax and Town Hall cards.
    @ViewBuilder
    private var nowCards: some View {
        if let typicalTax {
            HomeTownTaxCard(estimate: typicalTax)
                .frame(maxWidth: .infinity, alignment: .top)
        }
        HomeTownHallCard()
            .frame(maxWidth: .infinity, alignment: .top)
    }

    // MARK: - Topics

    private var topicColumns: [GridItem] {
        let count: Int
        if isPadLayout {
            count = dynamicTypeSize.isAccessibilitySize ? 2 : 5
        } else {
            count = dynamicTypeSize.isAccessibilitySize ? 1 : 2
        }
        return Array(repeating: GridItem(.flexible(), spacing: 12, alignment: .top), count: count)
    }

    private var topicsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("What would you like to understand?")

            LazyVGrid(columns: topicColumns, spacing: 12) {
                ForEach(BudgetLiveTopic.allCases) { topic in
                    NavigationLink {
                        BudgetLiveTopicView(topic: topic)
                    } label: {
                        BudgetLiveTopicTile(
                            title: topic.title,
                            hint: topic.hint,
                            systemImage: topic.systemImage,
                            colors: topic.colors
                        )
                    }
                    .buttonStyle(.plain)
                }

                // Nine topics leave a gap in the grid; the whole list fills it.
                NavigationLink {
                    BudgetLiveParityView()
                } label: {
                    BudgetLiveTopicTile(
                        title: "All topics",
                        hint: "Browse or search all \(BudgetLiveParityCatalog.routeCount) pages",
                        systemImage: "square.grid.2x2.fill",
                        colors: Self.allTopicsColors
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    /// The plain card's colours, so the last tile doesn't read as a tenth topic.
    private static let allTopicsColors = BudgetLiveTopic.Colors(
        band: RiverheadTheme.Surface.card,
        line: RiverheadTheme.softBorder,
        mark: RiverheadTheme.accent,
        ink: RiverheadTheme.accent
    )

    // MARK: - Goals

    private var goalsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Start with your goal")

            VStack(spacing: 0) {
                link(Budget2027Status.title(), Budget2027Status.summary(), icon: "doc.text.fill", topic: .budget, isFirst: true) {
                    WebContentView(url: Budget2027Status.url, title: Budget2027Status.pageTitle)
                }
                link(
                    "What does this mean for my tax bill?",
                    "Estimate the Town portion, see a simple receipt, and understand what drives the number.",
                    icon: "house.and.flag.fill", topic: .taxes
                ) {
                    MyTaxesView()
                }
                action(
                    "Where is the money going?",
                    "Opens the Budget tab: spending, reserves, debt, payroll and source documents.",
                    icon: "chart.pie.fill", topic: .finances
                ) {
                    selectedTabRaw = "budget"
                }
                link(
                    "What do the budget words mean?",
                    "Whiteboard-style explainers for levy, reserves, fund balance, debt and recurring costs.",
                    icon: "rectangle.on.rectangle.angled", topic: .help
                ) {
                    BudgetExplainersView()
                }
                link(
                    "What should I ask at a meeting?",
                    "Turn budget signals into plain-language questions for the Town Board, using this app’s 2027 model.",
                    icon: "person.wave.2.fill", topic: .board
                ) {
                    Budget2027LabView()
                }
            }
            .riverheadCard(padding: 0)

            VStack(alignment: .leading, spacing: 10) {
                Text("Know what kind of number you are seeing")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(RiverheadTheme.textPrimary)

                Text("This app mixes official documents, tables taken from them, and its own modeling. Treat a modeled figure as a guide, then check the final one with the Town.")
                    .font(.footnote)
                    .foregroundStyle(RiverheadTheme.textSecondary)

                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) { sourceBadges }
                    VStack(alignment: .leading, spacing: 8) { sourceBadges }
                }
            }
            .fixedSize(horizontal: false, vertical: true)
            .riverheadCard()
        }
    }

    @ViewBuilder
    private var sourceBadges: some View {
        sourceBadge("Official docs", icon: "building.columns.fill", topic: .board)
        sourceBadge("Extracted data", icon: "tablecells.fill", topic: .taxes)
        sourceBadge("App model", icon: "function", topic: .budget)
    }

    private func sourceBadge(_ title: String, icon: String, topic: BudgetLiveTopic) -> some View {
        Label(title, systemImage: icon)
            .font(.caption.weight(.semibold))
            .foregroundStyle(topic.colors.ink)
            .lineLimit(1)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(topic.colors.band, in: Capsule())
            .accessibilityElement(children: .combine)
            .accessibilityLabel(title)
    }

    // MARK: - More tools

    private var moreToolsSection: some View {
        VStack(spacing: 12) {
            HomeToolGroup(title: "Accountability and oversight", icon: "eye.fill") {
                link(
                    "Council Scorecard",
                    "Grades, campaign donations, and accountability flags for every board member.",
                    icon: "checkmark.seal.fill", topic: .board
                ) {
                    CouncilScorecardView()
                }
                link(
                    "Procurement Watch",
                    "Check professional-service, sole-source, and master developer contract exceptions.",
                    icon: "doc.text.magnifyingglass", topic: .spending
                ) {
                    ProcurementPolicyWatchView()
                }
                link(
                    "Campaign Donation Ethics",
                    "Understand the $1,000 aggregation rule and the Petrocelli donor watch.",
                    icon: "checkmark.shield", topic: .elections
                ) {
                    RiverheadCampaignContributionsView()
                }
                link(
                    "Off-Balance Liabilities",
                    "Costs that come later, such as debt, pensions and deferred maintenance, and press on future budgets.",
                    icon: "exclamationmark.triangle.fill", topic: .finances
                ) {
                    OffBalanceLiabilitiesView()
                }
                link(
                    "Budget Signals",
                    "Funds and departments that show unusual growth, gaps, or risks worth watching.",
                    icon: "waveform.path.ecg.rectangle", topic: .spending
                ) {
                    BudgetSignalsView()
                }
            }

            HomeToolGroup(title: "Budget deep dive", icon: "chart.bar.doc.horizontal.fill") {
                link(
                    "Ask AI",
                    "Get plain-English help with budget questions and hearing prep.",
                    icon: "sparkles.rectangle.stack.fill", topic: .help
                ) {
                    AskAIView()
                }
                link(
                    "Budget Overview",
                    "Town-wide \(BudgetStages.currentYear.map(String.init) ?? "2027") Adopted Budget snapshot and spending by fund.",
                    icon: "chart.pie.fill", topic: .finances
                ) {
                    BudgetOverviewShiftView()
                }
                link(
                    "Budget Supplement Explorer",
                    "The 2027 Budget Supplement, line by line: what changed from 2026 and where the adopted budget fell short of department requests.",
                    icon: "text.magnifyingglass", topic: .budget
                ) {
                    BudgetSupplementExplorerView()
                }
                link(
                    "2027 Model Whiteboard",
                    "This app’s whiteboard of 2027 pressures, made before the Board adopted the budget on November 17, 2026.",
                    icon: "pencil.and.outline", topic: .budget
                ) {
                    Budget2027ExecutiveWhiteboardView()
                }
                link(
                    "Expert View",
                    "Full analyst-level context: fund detail, debt schedules, reserve trends, and more.",
                    icon: "brain.head.profile", topic: .finances
                ) {
                    ExpertTabView()
                }
            }
        }
    }

    // MARK: - Town services

    private var servicesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Town services")

            VStack(spacing: 0) {
                action("Watch Channel 22", "Town meetings and shows.", icon: "tv.fill", topic: .board, isFirst: true, opensOutside: true) {
                    openURL(channel22URL)
                }
                link("News and events", "Hearings, meetings, notices.", icon: "megaphone.fill", topic: .board) {
                    NewsAndEventsView()
                }
                link("Departments", "Find the right office or contact.", icon: "list.bullet.rectangle.portrait", topic: .board) {
                    DepartmentsView()
                }
                link("Contact Town Hall", "Addresses and phone numbers.", icon: "phone.fill", topic: .board) {
                    ContactView()
                }
                action(
                    "Report a code concern",
                    "File a complaint directly with Code Enforcement.",
                    icon: "exclamationmark.bubble.fill", topic: .board, opensOutside: true
                ) {
                    openURL(codeEnforcementURL)
                }
            }
            .riverheadCard(padding: 0)
        }
    }

    // MARK: - Official resources

    private var resourcesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Official resources")

            VStack(alignment: .leading, spacing: 8) {
                Text("Town of Riverhead website")
                    .font(.headline)
                    .foregroundStyle(RiverheadTheme.textPrimary)

                Text("When in doubt, check the official website for adopted budgets, legal notices, calendars, and forms.")
                    .font(.subheadline)
                    .foregroundStyle(RiverheadTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)

                Button {
                    openURL(townWebsiteURL)
                } label: {
                    Label("Open townofriverheadny.gov", systemImage: "safari")
                        .font(.footnote.weight(.semibold))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .tint(RiverheadTheme.accent)
                .padding(.top, 4)
            }
            .riverheadCard()
        }
    }

    // MARK: - Disclaimer

    private var disclaimerSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Important")
                .font(.footnote.weight(.bold))
                .foregroundStyle(RiverheadTheme.textPrimary)

            Text("""
This app is a **community-built, unofficial helper**. It does not issue bills, collect payments, or record official filings. Do not rely on it for legal deadlines or final dollar amounts.

Use it to share, analyze, and compare public data from governmental entities throughout New York, especially the Town of Riverhead. The information comes from official government sources and public transparency resources, but the developer cannot guarantee data accuracy or completeness.

Always confirm with:
• Your actual tax bill and receipts
• The Town’s adopted budget documents
• The original agency source or responsible government office
""")
            .font(.footnote)
            .foregroundStyle(RiverheadTheme.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
        }
        .riverheadCard()
    }

    // MARK: - Shared pieces

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.title3.weight(.bold))
            .foregroundStyle(RiverheadTheme.textPrimary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityAddTraits(.isHeader)
    }

    /// A row that opens a screen inside the app.
    private func link<Destination: View>(
        _ title: String,
        _ detail: String,
        icon: String,
        topic: BudgetLiveTopic,
        isFirst: Bool = false,
        @ViewBuilder destination: @escaping () -> Destination
    ) -> some View {
        NavigationLink {
            destination()
        } label: {
            HomeRow(title: title, detail: detail, icon: icon, topic: topic, isFirst: isFirst, opensOutside: false)
        }
        .buttonStyle(.plain)
    }

    /// A row that does something else: changes tab, or opens the Town's website.
    private func action(
        _ title: String,
        _ detail: String,
        icon: String,
        topic: BudgetLiveTopic,
        isFirst: Bool = false,
        opensOutside: Bool = false,
        perform: @escaping () -> Void
    ) -> some View {
        Button(action: perform) {
            HomeRow(title: title, detail: detail, icon: icon, topic: topic, isFirst: isFirst, opensOutside: opensOutside)
        }
        .buttonStyle(.plain)
        .accessibilityHint(opensOutside ? "Opens the Town’s website." : "")
    }
}

/// The website's colours for text on its navy: body copy, and the farmland's
/// own green for the line that explains the map.
private enum HeroInk {
    static let text = Color(uiColor: UIColor(webHex: 0xD7E7F4))
    static let farmland = Color(uiColor: UIColor(webHex: 0xA9DCB6))
}

/// One line of a list on the home screen: the topic's icon, what the reader
/// gets, and where it leads. A hairline separates it from the row above.
private struct HomeRow: View {
    let title: String
    let detail: String
    let icon: String
    let topic: BudgetLiveTopic
    let isFirst: Bool
    let opensOutside: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            BudgetLiveTopicIcon(systemImage: icon, topic: topic)

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(RiverheadTheme.textPrimary)
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(RiverheadTheme.textSecondary)
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)

            Image(systemName: opensOutside ? "arrow.up.right" : "chevron.right")
                .font(.caption.weight(.bold))
                .foregroundStyle(RiverheadTheme.textSecondary)
                .padding(.top, 12)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
        .overlay(alignment: .top) {
            if !isFirst {
                Rectangle()
                    .fill(RiverheadTheme.softBorder)
                    .frame(height: 1)
                    .padding(.leading, 66)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// A list of tools that stays folded until the reader asks for it.
private struct HomeToolGroup<Rows: View>: View {
    let title: String
    let icon: String
    @ViewBuilder let rows: Rows

    @State private var isOpen = false

    var body: some View {
        VStack(spacing: 0) {
            Button {
                withMotionAnimation(.easeOut(duration: 0.2)) { isOpen.toggle() }
            } label: {
                HStack(spacing: 8) {
                    Label(title, systemImage: icon)
                    Spacer(minLength: 8)
                    Image(systemName: "chevron.down")
                        .font(.caption.weight(.bold))
                        .rotationEffect(.degrees(isOpen ? 180 : 0))
                        .accessibilityHidden(true)
                }
                .font(.body.weight(.semibold))
                .foregroundStyle(RiverheadTheme.textPrimary)
                .padding(16)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(isOpen ? "Expanded" : "Collapsed")

            if isOpen {
                rows
            }
        }
        .riverheadCard(padding: 0)
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        HomeView()
            .environment(RBBudgetStore())
    }
}
