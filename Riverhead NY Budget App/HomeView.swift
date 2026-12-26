//
//  HomeView.swift
//  Riverhead NY Budget App
//
//  The home screen, laid out as the website's home page is: the Town itself and a search, the Town tax, Town Hall and
//  budget cards, then the nine topics, each with one fact. The facts and the list of new pages come from the home page's
//  own data (page-home.json). The Town's services follow.
//

import SwiftUI

@MainActor
struct HomeView: View {
    @Environment(\.openURL) private var openURL
    @Environment(RBBudgetStore.self) private var store
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    private var isPadLayout: Bool { horizontalSizeClass == .regular }

    @State private var front: WebHome?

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
            VStack(spacing: 24) {
                hero
                dataStatusBanner
                if isPadLayout {
                    HStack(alignment: .top, spacing: 16) { nowCards }
                } else {
                    VStack(spacing: 14) { nowCards }
                }
                topicsSection
                checkCard
                servicesSection
                disclaimerSection
            }
            .frame(maxWidth: 1120)
            .padding(.horizontal, isPadLayout ? 24 : 16)
            .padding(.vertical, isPadLayout ? 24 : 20)
            .frame(maxWidth: .infinity)
        }
        .background(RiverheadTheme.Surface.page.ignoresSafeArea())
        .task {
            if front == nil { front = await WebPages.bundledHome() }
            if let newest = await WebPages.newestHome() { front = newest }
        }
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

    /// As the website's home page opens: the Town tax, Town Hall and the budget.
    @ViewBuilder
    private var nowCards: some View {
        if let typicalTax {
            HomeTownTaxCard(estimate: typicalTax)
                .frame(maxWidth: .infinity, alignment: .top)
        }
        VStack(spacing: 14) {
            HomeTownHallCard()
            if let fresh = front?.fresh, !fresh.isEmpty { newPagesCard(fresh) }
        }
        .frame(maxWidth: .infinity, alignment: .top)
        glanceCard
            .frame(maxWidth: .infinity, alignment: .top)
    }

    private func newPagesCard(_ pages: [WebLink]) -> some View {
        PageCard(title: "New pages") {
            ForEach(pages.indices, id: \.self) { index in
                if index > 0 { Divider() }
                NavigationLink {
                    SitePage(pages[index].href)
                } label: {
                    PageLinkLabel(title: pages[index].title, detail: pages[index].detail)
                }
                .buttonStyle(.plain)
            }
        }
    }

    @ViewBuilder
    private var glanceCard: some View {
        if let year = BudgetStages.currentYear, let doc = BudgetStages.current, let town = doc.townWide, let prior = BudgetStages.prior?.townWide {
            PageCard(title: "The \(String(year)) budget at a glance") {
                VStack(alignment: .leading, spacing: 4) {
                    Text(dollars(doc.totals.appropriations))
                        .font(.title.bold())
                        .monospacedDigit()
                        .foregroundStyle(RiverheadTheme.title)
                    Text("across all funds.\(BudgetStages.adoptionNote(year).map { " The Town Board " + $0.replacingOccurrences(of: "adopted ", with: "adopted it on ") + "." } ?? "") The town-wide levy, the part raised from property taxes on every bill, is \(dollars(town.levy)).")
                        .font(.subheadline)
                        .foregroundStyle(RiverheadTheme.textBody)
                        .fixedSize(horizontal: false, vertical: true)
                }
                pair("Town-wide levy", year: year, before: prior.levy, now: town.levy, text: dollars)
                pair("Town-wide tax rate, per $1,000 of assessed value", year: year, before: town.priorRate, now: town.rate) {
                    "$" + $0.formatted(.number.precision(.fractionLength(3)))
                }
                NavigationLink {
                    RiverheadBudgetHubView()
                } label: {
                    PageLinkLabel(title: "The whole \(String(year)) budget")
                }
                .buttonStyle(.plain)
            }
        }
    }

    /// One figure, the year before and now.
    private func pair(_ title: String, year: Int, before: Double, now: Double, text: (Double) -> String) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Text("\(title), \(now >= before ? "up" : "down") \(percent(abs(now / before - 1) * 100, digits: 2))")
                .font(.subheadline.bold())
                .foregroundStyle(RiverheadTheme.title)
                .fixedSize(horizontal: false, vertical: true)
            BarRow(label: String(year - 1), value: text(before), share: before / max(before, now), color: RiverheadTheme.Series.slate)
            BarRow(label: String(year), value: text(now), share: now / max(before, now), color: RiverheadTheme.Series.blue)
        }
    }

    // MARK: - Topics

    private var topicsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("What would you like to understand?")
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12, alignment: .top), count: isPadLayout ? 3 : 1), spacing: 12) {
                ForEach(BudgetLiveTopic.allCases) { topic in
                    HomeTopicCard(topic: topic, fact: front?.facts.first { $0.topic == topic.title })
                }
            }
            NavigationLink {
                BudgetLiveParityView()
            } label: {
                PageLinkLabel(title: "Find a page by name", detail: "All \(BudgetLiveParityCatalog.routeCount) pages, in one list.")
                    .padding(.horizontal, 16)
                    .padding(.vertical, 6)
                    .riverheadCard(padding: 0)
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Checking a figure

    private var checkCard: some View {
        PageCard(title: "How to check a figure", subtitle: "Each figure is labelled as reported by the Town, calculated here, or projected.") {
            VStack(spacing: 0) {
                ForEach(["/answers/", "/guide/", "/sources/", "/data-quality/"], id: \.self) { path in
                    if path != "/answers/" { Divider() }
                    NavigationLink {
                        SitePage(path)
                    } label: {
                        PageLinkLabel(title: BudgetLiveParityCatalog.route(at: path).title)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Town services

    private var servicesSection: some View {
        HubCard("Town services") {
            action("Watch Channel 22", "Town meetings and shows.", symbol: "tv.fill") { openURL(channel22URL) }
            HubLink("News and events", "Hearings, meetings and notices.", symbol: "megaphone.fill", topic: .board) { NewsAndEventsView() }
            HubLink("Departments", "Find the right office and its phone number.", symbol: "building.2.fill", topic: .board) { DepartmentsView() }
            HubLink("Contact Town Hall", "Addresses and phone numbers.", symbol: "phone.fill", topic: .board) { ContactView() }
            action("Report a code concern", "File a complaint directly with Code Enforcement.", symbol: "exclamationmark.bubble.fill") { openURL(codeEnforcementURL) }
            action("The Town’s website", "Adopted budgets, legal notices, calendars and forms.", symbol: "safari.fill") { openURL(townWebsiteURL) }
        }
    }

    /// A line that opens the Town's website.
    private func action(_ title: String, _ detail: String, symbol: String, perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            HubRow(title: title, detail: detail, symbol: symbol, topic: .board, opensOutside: true)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Opens the Town’s website.")
    }

    // MARK: - Disclaimer

    private var disclaimerSection: some View {
        PageCard(title: "An independent guide") {
            Text(markdown("This app is a **community-built, unofficial helper**. The Town of Riverhead does not run, approve or endorse it. It does not issue bills, collect payments or record official filings.\n\nThe information comes from official government sources and public records, but its accuracy and completeness cannot be guaranteed. Before a deadline or a final dollar amount, check your tax bill, the Town’s adopted budget, or the office responsible."))
                .font(.footnote)
                .foregroundStyle(RiverheadTheme.textBody)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    // MARK: - Shared pieces

    private func sectionTitle(_ title: String) -> some View {
        Text(title)
            .font(.title2.bold())
            .foregroundStyle(RiverheadTheme.title)
            .frame(maxWidth: .infinity, alignment: .leading)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityAddTraits(.isHeader)
    }
}

/// One topic: its name, the fact the website introduces it with, a link to where the fact is, and the topic's pages.
private struct HomeTopicCard: View {
    let topic: BudgetLiveTopic
    let fact: WebHome.Fact?

    private var colors: BudgetLiveTopic.Colors { topic.colors }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(topic.title, systemImage: topic.systemImage)
                .font(.headline)
                .foregroundStyle(colors.ink)
                .accessibilityAddTraits(.isHeader)
            if let fact {
                VStack(alignment: .leading, spacing: 3) {
                    Text(fact.figure)
                        .font(.title.bold())
                        .foregroundStyle(RiverheadTheme.title)
                    Text(fact.text)
                        .font(.subheadline)
                        .foregroundStyle(RiverheadTheme.textBody)
                }
                .accessibilityElement(children: .combine)
                if let share = fact.share { bar(share, mark: fact.mark) }
            } else {
                Text(topic.hint + ".")
                    .font(.subheadline)
                    .foregroundStyle(RiverheadTheme.textBody)
            }
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                if let fact {
                    NavigationLink {
                        SitePage(fact.href)
                    } label: {
                        link(fact.title, symbol: "arrow.right")
                    }
                }
                Spacer(minLength: 0)
                NavigationLink {
                    BudgetLiveTopicView(topic: topic)
                } label: {
                    link("\(BudgetLiveParityCatalog.routes(in: topic).count) pages", symbol: "chevron.right")
                }
                .accessibilityLabel("\(topic.title), all \(BudgetLiveParityCatalog.routes(in: topic).count) pages")
            }
            .buttonStyle(.plain)
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(colors.band, in: RoundedRectangle(cornerRadius: RiverheadTheme.Radius.card, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: RiverheadTheme.Radius.card, style: .continuous).strokeBorder(colors.line, lineWidth: 1))
    }

    private func link(_ title: String, symbol: String) -> some View {
        HStack(spacing: 5) {
            Text(title)
            Image(systemName: symbol).font(.caption.weight(.bold)).accessibilityHidden(true)
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(RiverheadTheme.title)
        .frame(minHeight: 36)
        .contentShape(Rectangle())
    }

    private func bar(_ share: Double, mark: Double?) -> some View {
        GeometryReader { box in
            ZStack(alignment: .leading) {
                Capsule().fill(RiverheadTheme.Surface.card)
                Capsule().fill(colors.mark).frame(width: box.size.width * share / 100)
                if let mark {
                    Rectangle()
                        .fill(RiverheadTheme.title)
                        .frame(width: 2, height: 16)
                        .offset(x: box.size.width * mark / 100)
                }
            }
        }
        .frame(height: 8)
        .accessibilityHidden(true)
    }
}

/// The website's colours for text on its navy: body copy, and the farmland's
/// own green for the line that explains the map.
private enum HeroInk {
    static let text = Color(uiColor: UIColor(webHex: 0xD7E7F4))
    static let farmland = Color(uiColor: UIColor(webHex: 0xA9DCB6))
}

// MARK: - Preview

#Preview {
    NavigationStack {
        HomeView()
            .environment(RBBudgetStore())
    }
}
