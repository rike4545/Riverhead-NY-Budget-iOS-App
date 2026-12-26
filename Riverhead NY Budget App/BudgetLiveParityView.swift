//
//  BudgetLiveParityView.swift
//  Riverhead NY Budget App
//
//  Every page of Riverhead Budget Live, in the website's nine topics and headed
//  sections (web/lib/site-menu.ts), with its labels. A page the app has a native
//  screen for opens that screen; every other page opens live, inside the app.
//  .github/scripts/check-parity-drift.mjs compares the `path:` values below with
//  the website's menu.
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

/// A headed list of pages inside a topic.
struct BudgetLiveSection: Identifiable, Hashable, Sendable {
    let title: String
    let routes: [BudgetLiveRoute]

    var id: String { title }
}

enum BudgetLiveParityCatalog {
    /// Pages with a screen written for the app, for their searches and calculators. Each needs its case in
    /// `parityDestination(for:)`.
    static let nativePaths: Set<String> = [
        "/tax-bill/",
        "/payroll/",
        "/search/",
        "/meetings/",
        "/funds/",
        "/programs/",
        "/compare/",
        "/workforce-by-title/",
        "/outliers/"
    ]

    /// Pages that open live, on the website, because they are a tool or change by the minute: a map, a form, the weather.
    /// Every other page is drawn from the website's page data (WebPage.swift).
    static let livePaths: Set<String> = [
        "/budget-changes/",
        "/budget-flow/",
        "/budget-reconciliation/",
        "/campaign-finance/",
        "/department-efficiency/",
        "/donation-map/",
        "/election-map/",
        "/fiscal-impact/",
        "/fiscal-impact-helper/",
        "/records/",
        "/resolution-builder/",
        "/weather/",
        "/workforce-by-title/#organization"
    ]

    /// The name of a page's data: "reserves" for "/reserves/".
    static func dataName(_ path: String) -> String {
        path.trimmingCharacters(in: CharacterSet(charactersIn: "/")).replacingOccurrences(of: "/", with: "-")
    }

    static func isDrawn(_ route: BudgetLiveRoute) -> Bool {
        !nativePaths.contains(route.path) && !livePaths.contains(route.path) && orderedRoutes.contains(route)
    }

    /// The page at an address in the menu.
    static func route(at path: String) -> BudgetLiveRoute {
        orderedRoutes.first { $0.path == path } ?? BudgetLiveRoute(title: "Riverhead Budget Live", path: path, systemImage: "globe", detail: "")
    }

    /// The website keeps its search outside the topics, and so does the app.
    static let search = BudgetLiveRoute(title: "Search all records", path: "/search/", systemImage: "magnifyingglass", detail: "Search budget lines, pay, votes and the pages of Town documents.")

    static func sections(in topic: BudgetLiveTopic) -> [BudgetLiveSection] {
        switch topic {
        case .taxes: taxes
        case .budget: budget
        case .finances: finances
        case .spending: spending
        case .pay: pay
        case .board: board
        case .land: land
        case .elections: elections
        case .help: help
        }
    }

    static func routes(in topic: BudgetLiveTopic) -> [BudgetLiveRoute] {
        sections(in: topic).flatMap(\.routes)
    }

    static let orderedRoutes: [BudgetLiveRoute] = [search] + BudgetLiveTopic.allCases.flatMap { routes(in: $0) }
    static let routeCount = orderedRoutes.count

    static var hasUniquePaths: Bool {
        Set(orderedRoutes.map(\.path)).count == orderedRoutes.count
    }

    /// The topic a page is listed under. The search and anything outside the menu count as help.
    static func topic(of path: String) -> BudgetLiveTopic {
        BudgetLiveTopic.allCases.first { topic in routes(in: topic).contains { $0.path == path } } ?? .help
    }

    /// The page a link on the website leads to, or nothing when it leads somewhere else. A page that is not in the menu, such
    /// as one fund's, opens live under its own address.
    static func route(to url: URL) -> BudgetLiveRoute? {
        let address = url.absoluteString
        guard address.hasPrefix(WebPage.site + "/") else { return nil }
        let place = address.dropFirst(WebPage.site.count).prefix { $0 != "#" && $0 != "?" }
        // A file, such as a data download, is not a page.
        guard place.hasSuffix("/") else { return nil }
        let path = String(place)
        return route(at: path)
    }

    static func isNative(_ route: BudgetLiveRoute) -> Bool {
        nativePaths.contains(route.path) || isDrawn(route)
    }

    /// One topic's pages that match a search.
    struct Match: Identifiable, Sendable {
        let topic: BudgetLiveTopic
        let routes: [BudgetLiveRoute]

        var id: String { topic.id }
    }

    /// The pages that hold every word of `query` in their title, their
    /// description, or the names of their section and topic, topic by topic. The
    /// labels use curly apostrophes and a keyboard may type straight ones, so
    /// both are read as the same mark.
    static func pages(matching query: String) -> [Match] {
        let words = folded(query).split(whereSeparator: \.isWhitespace)
        guard !words.isEmpty else { return [] }

        return BudgetLiveTopic.allCases.compactMap { topic in
            let found = sections(in: topic).flatMap { section in
                section.routes.filter { route in
                    let text = folded([route.title, route.detail, section.title, topic.title].joined(separator: " "))
                    return words.allSatisfy { text.contains($0) }
                }
            }
            return found.isEmpty ? nil : Match(topic: topic, routes: found)
        }
    }

    private static func folded(_ text: String) -> String {
        text.replacingOccurrences(of: "’", with: "'")
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }

    private static let taxes: [BudgetLiveSection] = [
        .init(title: "Your taxes", routes: [
            .init(title: "Your property taxes", path: "/tax-bill/", systemImage: "house.and.flag.fill", detail: "Estimate the Town part of your property-tax bill from your home’s assessed value."),
            .init(title: "Where your Town levy goes", path: "/taxpayer-impact/", systemImage: "dollarsign.arrow.circlepath", detail: "How the Town levy divides among its funds, and what that means in your own tax dollars."),
            .init(title: "Assessment roll", path: "/assessment/", systemImage: "house.fill", detail: "The 2026 assessment rolls in graphs: value by property class, exemptions and home values."),
            .init(title: "Population and tax base", path: "/community/", systemImage: "person.3.fill", detail: "Population, the value of the tax base, the largest taxpayers and assessment disputes.")
        ]),
        .init(title: "Limits and breaks", routes: [
            .init(title: "Property-tax cap", path: "/tax-cap/", systemImage: "percent", detail: "How the State’s levy limit works, what an override does, and Riverhead’s audited record."),
            .init(title: "The tax-cap letter, checked", path: "/tax-cap-letter/", systemImage: "envelope.open.fill", detail: "The Suffolk supervisors’ October 2026 letter on the tax cap, checked against Riverhead’s record."),
            .init(title: "A 0% or 1% levy for 2027", path: "/zero-percent-2027/", systemImage: "0.circle.fill", detail: "What holding the 2027 levy increase to zero or one percent would take."),
            .init(title: "IDA tax breaks", path: "/ida/", systemImage: "building.columns", detail: "What the Riverhead Industrial Development Agency’s projects were spared in taxes, paid back in PILOTs and reported in jobs.")
        ]),
        .init(title: "Household budgets", routes: [
            .init(title: "Energy bills and Albany", path: "/energy-bills/", systemImage: "bolt.fill", detail: "What the State Comptroller found about rising utility bills, what it means for LIPA and National Grid customers, and what the Legislature could do."),
            .init(title: "Optimum cable franchise and Verizon", path: "/cable-franchise/", systemImage: "tv.fill", detail: "The 2016 Optimum franchise terms, the fees the Town receives, when it is due for renewal, and whether Verizon could compete."),
            .init(title: "Social Security and Riverhead", path: "/social-security/", systemImage: "person.text.rectangle.fill", detail: "What the 2026 Trustees Report says about a shortfall in 2032, and what it would mean for Riverhead households and the Town.")
        ])
    ]

    private static let budget: [BudgetLiveSection] = [
        .init(title: "The budget", routes: [
            .init(title: "The 2027 budget", path: "/tentative-2027/", systemImage: "doc.text.fill", detail: "The Town’s 2027 budget, from the Tentative and Preliminary to the budget the Board adopted on November 17, 2026."),
            .init(title: "What changed from 2026", path: "/what-changed/", systemImage: "arrow.left.arrow.right", detail: "What changes most from the 2026 budget to 2027."),
            .init(title: "Budget amendments", path: "/budget-amendments-2027/", systemImage: "doc.badge.plus", detail: "The amendments the Board adopted on October 20, 2026, line by line, and what they did to the levy and the tax rate."),
            .init(title: "Where the money goes (flow chart)", path: "/budget-flow/", systemImage: "arrow.triangle.branch", detail: "The 2027 adopted budget in one picture: from each kind of revenue, through the funds, to what it pays for."),
            .init(title: "How the budget is adopted", path: "/budget-adoption/", systemImage: "arrow.triangle.branch", detail: "Every budget since 2005: what the Board changed in each Tentative, and whether it voted to adopt.")
        ]),
        .init(title: "Forecasts and what-ifs", routes: [
            .init(title: "2027 forecast", path: "/predict-2027/", systemImage: "chart.line.uptrend.xyaxis.circle.fill", detail: "This site’s September model beside the Tentative, Preliminary and adopted 2027 budget."),
            .init(title: "Three-year outlook, 2028 to 2030", path: "/three-year-outlook/", systemImage: "calendar.badge.clock", detail: "This site’s own projection of the General Fund: what today’s services would cost, with sliders to test it."),
            .init(title: "Ways to cut 2027 spending", path: "/spending-reduction-2027/", systemImage: "scissors.circle.fill", detail: "How the retirement incentive and sourced line trims could have closed the gap the website’s September model projected."),
            .init(title: "Try your own budget", path: "/scenarios/", systemImage: "slider.horizontal.3", detail: "Close the gap between projected 2027 spending and the tax cap with your own mix of trims, savings and revenue.")
        ]),
        .init(title: "Neighboring towns", routes: [
            .init(title: "Brookhaven’s 2027 budget", path: "/brookhaven-2027/", systemImage: "map.fill", detail: "Brookhaven’s 2027 Tentative budget beside Riverhead’s, and ideas Riverhead could borrow."),
            .init(title: "Southold’s 2027 budget", path: "/southold-2027/", systemImage: "mappin.and.ellipse", detail: "Southold’s 2027 Tentative budget beside Riverhead’s: savings, the tax cap, police and garbage charges.")
        ])
    ]

    private static let finances: [BudgetLiveSection] = [
        .init(title: "Money in and out", routes: [
            .init(title: "Revenue", path: "/revenue/", systemImage: "arrow.down.left.circle.fill", detail: "Every revenue stream since 2018: what each was estimated to bring in, and what it did."),
            .init(title: "Grants", path: "/grants/", systemImage: "gift.circle.fill", detail: "Grants and State and federal aid received since 2018, with each award and the Town’s share."),
            .init(title: "Budget by fund", path: "/funds/", systemImage: "building.columns", detail: "Every operating fund, down through department and category to each account line."),
            .init(title: "General Fund", path: "/general-fund/", systemImage: "chart.line.uptrend.xyaxis", detail: "General Fund spending, tax levy and revenue, year by year since 2005."),
            .init(title: "Compare budgets", path: "/compare/", systemImage: "chart.bar.doc.horizontal", detail: "What each fund was given in each adopted budget, year against year.")
        ]),
        .init(title: "Savings and debt", routes: [
            .init(title: "Savings and reserves", path: "/reserves/", systemImage: "banknote.fill", detail: "The Town’s savings, its own minimum, the rules of nearby towns, and what spending some would do."),
            .init(title: "How savings were used", path: "/fund-balance-draws/", systemImage: "arrow.down.right.circle.fill", detail: "Every 2026 resolution that spent savings beyond what the adopted budget set aside."),
            .init(title: "Projects and borrowing", path: "/capital-debt/", systemImage: "building.2.crop.circle", detail: "Every bond and note outstanding, the repayment schedule, and a borrowing calculator."),
            .init(title: "Capital spending, 2019 to 2025", path: "/capital-spending/", systemImage: "hammer.fill", detail: "Where $41.5 million went, who paid for it, and how the Town’s reports to the State compare with the audits."),
            .init(title: "Credit rating", path: "/credit-rating/", systemImage: "seal.fill", detail: "Riverhead’s Moody’s rating beside other Suffolk towns, and what moves a rating.")
        ]),
        .init(title: "Results over time", routes: [
            .init(title: "Financial health", path: "/analytics/", systemImage: "waveform.path.ecg", detail: "Levy growth, spending, savings and other measures side by side, with the signals worth watching."),
            .init(title: "Fiscal history, 2007 onward", path: "/fiscal-history/", systemImage: "clock.arrow.circlepath", detail: "The General Fund budget plan since 2007, recent actual revenues and spending, and the latest debt balance."),
            .init(title: "Annual financial report", path: "/annual-report/", systemImage: "doc.text.magnifyingglass", detail: "What happened with the money in 2025: plan against actual, surplus and savings, for each fund.")
        ])
    ]

    private static let spending: [BudgetLiveSection] = [
        .init(title: "By service", routes: [
            .init(title: "Spending by service", path: "/programs/", systemImage: "square.grid.3x3.fill", detail: "The budget regrouped into the services the Town performs, with pension and health costs included."),
            .init(title: "Police spending and crime", path: "/police-crime/", systemImage: "shield.lefthalf.filled", detail: "What the Town budgets for police, beside the crime its department reports to the State."),
            .init(title: "School resource officers", path: "/school-resource-officers/", systemImage: "building.columns.circle.fill", detail: "Who pays for the officers in Riverhead schools, and each way of paying that has been proposed."),
            .init(title: "Ambulance funding", path: "/rvac-funding/", systemImage: "staroflife.fill", detail: "The Ambulance District’s taxes, medical billing and contract with the volunteer ambulance corps."),
            .init(title: "Road spending", path: "/road-spending/", systemImage: "road.lanes", detail: "What Riverhead spends maintaining each mile of its own roads, against every other Suffolk town.")
        ]),
        .init(title: "Against the budget", routes: [
            .init(title: "Budget vs. actual spending", path: "/budget-accuracy/", systemImage: "scope", detail: "Where budgeted amounts and actual spending drift far apart."),
            .init(title: "Budget changes the Board approved", path: "/budget-changes/", systemImage: "arrow.triangle.2.circlepath", detail: "Every budget change the Town Board has passed this year, by where the money came from."),
            .init(title: "Budget reconciliation", path: "/budget-reconciliation/", systemImage: "checklist", detail: "The 2026 adopted budget beside the amended budget, fund by fund, with the resolutions that may need a second look."),
            .init(title: "Unusual spending patterns", path: "/outliers/", systemImage: "exclamationmark.triangle.fill", detail: "Large budget swings from one year to the next that are worth a closer look."),
            .init(title: "Department efficiency", path: "/department-efficiency/", systemImage: "speedometer", detail: "Departments compared on spending, growth and budget accuracy, with the lines a review would start from.")
        ]),
        .init(title: "Contracts and lawyers", routes: [
            .init(title: "Contracts and bids", path: "/contracts/", systemImage: "doc.on.doc.fill", detail: "Bid awards, extensions, purchases, change orders and service agreements, with the vendor and amount."),
            .init(title: "Legal costs", path: "/legal-costs/", systemImage: "briefcase.fill", detail: "What the Town spends on outside lawyers, its Town Attorney’s office and claims, by year."),
            .init(title: "Regional CPF counsel", path: "/regional-cpf-counsel/", systemImage: "person.fill.checkmark", detail: "The regional Community Preservation Fund attorney that a 2024 State law requires.")
        ])
    ]

    private static let pay: [BudgetLiveSection] = [
        .init(title: "Pay", routes: [
            .init(title: "Employee pay and overtime", path: "/payroll/", systemImage: "person.text.rectangle.fill", detail: "What employees were paid since 2018, the salaries the Board authorized, and the raises between them."),
            .init(title: "Top earners and overtime", path: "/top-earners/", systemImage: "chart.bar.xaxis", detail: "How many people the Town paid $100,000 and $200,000 or more, how Riverhead compares with Newsday’s 2025 count of Long Island’s towns and cities, and what makes up its police pay."),
            .init(title: "Management pay and benefits", path: "/management-compensation/", systemImage: "person.crop.rectangle.badge.plus", detail: "Four appointed positions moved to fully employer-paid health premiums, and the 2026 raises that followed for two of them."),
            .init(title: "Supervisor’s office pay compared", path: "/supervisor-office-pay/", systemImage: "person.2.fill", detail: "The 2026 salaries of the Supervisor’s office beside Southampton, Southold, Smithtown, Huntington and Brookhaven."),
            .init(title: "Elected officials and pensions", path: "/officials/", systemImage: "person.crop.rectangle.stack.fill", detail: "The elected officials in office now, and which of them also collect a State pension.")
        ]),
        .init(title: "Jobs and benefits", routes: [
            .init(title: "Town jobs and staffing", path: "/workforce-by-title/", systemImage: "person.3.sequence.fill", detail: "How many employees hold each job title and work in each department, 2022 to 2025."),
            .init(title: "Organization chart", path: "/workforce-by-title/#organization", systemImage: "chart.bar.doc.horizontal.fill", detail: "How the Town is organized, from the offices residents elect to every department."),
            .init(title: "Fringe benefits", path: "/fringe-benefits/", systemImage: "gift.fill", detail: "The yearly Town-paid allowance elected officials and a few managers get on top of salary."),
            .init(title: "2026 retirement buyout", path: "/buyout/", systemImage: "person.badge.minus", detail: "The 2026 retirement incentive: who was eligible, how many took it, and what it saves.")
        ])
    ]

    private static let board: [BudgetLiveSection] = [
        .init(title: "Votes and meetings", routes: [
            .init(title: "Board votes", path: "/meetings/", systemImage: "checklist.checked", detail: "Each resolution’s outcome, each member’s vote, and the Town’s statement of its cost."),
            .init(title: "How each member votes", path: "/board-votes/", systemImage: "hand.raised.fill", detail: "How each Town Board member voted when the Board split, and who votes with whom."),
            .init(title: "Board attendance", path: "/board-attendance/", systemImage: "person.crop.circle.badge.xmark", detail: "How many meetings each Town Board member has missed, by term and by year since 2015, and what an absence changes."),
            .init(title: "Cost of Board decisions", path: "/fiscal-impact/", systemImage: "doc.badge.gearshape.fill", detail: "The Town’s own statement of what each resolution costs, beside a realistic read of it.")
        ]),
        .init(title: "People in office", routes: [
            .init(title: "Elected officials and their terms", path: "/town-history/", systemImage: "clock.arrow.circlepath", detail: "Every elected Town official in office now, when the term ends and when the seat is next on the ballot, and who has served since 2004."),
            .init(title: "Supervisor’s promises", path: "/supervisor-promises/", systemImage: "checkmark.bubble.fill", detail: "What Supervisor Jerry Halpin promised and says he has done, checked against votes, budgets and resolutions."),
            .init(title: "State of the Town addresses", path: "/state-of-the-town/", systemImage: "megaphone.fill", detail: "What each Supervisor since 2010 said in inaugural and State of the Town addresses, and what the law requires."),
            .init(title: "Following how the Town is governed", path: "/governance-accountability/", systemImage: "person.3.sequence.fill", detail: "The decisions, public costs, services and results residents can check.")
        ]),
        .init(title: "Keeping residents informed", routes: [
            .init(title: "A 90-day communications plan", path: "/communications-plan/", systemImage: "megaphone.fill", detail: "A 90-day proposal to make Town news regular and easy to find, beside what the Town tells residents now."),
            .init(title: "Open Meetings Law", path: "/open-meetings/", systemImage: "person.2.wave.2.fill", detail: "What the law requires of the Town’s boards, how the Board’s own rules compare, and what the records show."),
            .init(title: "Officials on social media", path: "/official-social-media/", systemImage: "bubble.left.and.bubble.right.fill", detail: "When an official’s social media account counts as government speech, and what that means for blocking residents."),
            .init(title: "Is the Town’s website accessible?", path: "/town-website/", systemImage: "accessibility", detail: "What a federal rule asks of the Town’s website by April 26, 2028, what a test of it found, and how to fix each problem.")
        ])
    ]

    private static let land: [BudgetLiveSection] = [
        .init(title: "Downtown", routes: [
            .init(title: "Town Square project", path: "/town-square/", systemImage: "building.2.fill", detail: "What the Town is building downtown and what it is spending: the land, the lease and the schedule."),
            .init(title: "Paid parking downtown", path: "/downtown-parking/", systemImage: "parkingsign.circle.fill", detail: "What a draft plan would charge in three downtown lots, the case for and against, and how the Town could handle it."),
            .init(title: "Train station project", path: "/train-station/", systemImage: "tram.fill", detail: "The Town’s parking lot across from the train station: what has been tried since 1997, where the 2026 request for developers stands, and what to ask before a deal is signed."),
            .init(title: "Downtown Pattern Book", path: "/pattern-book/", systemImage: "building.2", detail: "The 2021 downtown design guide, why it was never written into the zoning code, and why doing that now may be a hard sell."),
            .init(title: "Downtown Arts District", path: "/arts-district/", systemImage: "paintpalette", detail: "The 1997 arts overlay downtown, the 2003 plan to widen it, options for doing so, and why the arts matter for community life.")
        ]),
        .init(title: "Elsewhere in Town", routes: [
            .init(title: "EPCAL at Calverton", path: "/epcal/", systemImage: "airplane", detail: "Where the failed sale of the Town’s Calverton land and the lawsuit stand, what the land earns and costs, and what to weigh next."),
            .init(title: "New Justice Court at 200 Howell", path: "/justice-court/", systemImage: "building.columns.fill", detail: "The plan to turn the former Town Hall into the Justice Court, its $6.5 million bond, and the grants that could help."),
            .init(title: "The former armory and the YMCA", path: "/armory/", systemImage: "shield.lefthalf.filled", detail: "The State law signed in December 2026 that lets the Town lease the former armory to the YMCA, and the Town’s letter of intent."),
            .init(title: "WoodSpring Suites rezoning", path: "/woodspring-hotel/", systemImage: "bed.double.fill", detail: "Why most of the Town Board resists an extended-stay hotel by Tanger, and what the record shows."),
            .init(title: "Roads that could flash flood", path: "/flash-flood-roads/", systemImage: "cloud.heavyrain.fill", detail: "The roads that flood in heavy rain, which of them run beside farms, and what it would cost to catch the water.")
        ]),
        .init(title: "Plans and housing", routes: [
            .init(title: "Comprehensive Plan tracker", path: "/comprehensive-plan/", systemImage: "map.circle.fill", detail: "Which 2024 Comprehensive Plan recommendations the Town Board has adopted, and which show no action."),
            .init(title: "2003 and 2024 plans compared", path: "/comprehensive-plans/", systemImage: "doc.on.doc", detail: "The 2003 Comprehensive Plan beside the 2024 update, subject by subject, in each plan’s own words."),
            .init(title: "Community Housing Plan", path: "/housing-plan/", systemImage: "house.lodge.fill", detail: "The 0.5% transfer tax for housing that four East End towns adopted, and the housing plan Riverhead would need first."),
            .init(title: "Vacant homes in Riverhead", path: "/housing-vacancy/", systemImage: "key.fill", detail: "How many Riverhead homes are vacant and why, beside Suffolk and the other towns, and what the Town can do.")
        ]),
        .init(title: "Open space", routes: [
            .init(title: "Community Preservation Fund", path: "/community-preservation-fund/", systemImage: "leaf.fill", detail: "What the 2% transfer tax has brought in, what the fund still owes, and whether the rate is still enough."),
            .init(title: "Preserved land", path: "/preserved-land/", systemImage: "leaf.fill", detail: "Every preserved farm parcel on a map: who holds the development rights, how many acres, and when."),
            .init(title: "Transfer of development rights", path: "/tdr/", systemImage: "arrow.left.arrow.right.square.fill", detail: "How farmland credits buy extra building room, what a credit costs, and the Walmart expansion.")
        ])
    ]

    private static let elections: [BudgetLiveSection] = [
        .init(title: "Results", routes: [
            .init(title: "Board election results", path: "/board-elections/", systemImage: "checkmark.rectangle.stack.fill", detail: "The vote counts that elected each current Town Board member, and what the job legally requires."),
            .init(title: "Election map", path: "/election-map/", systemImage: "map.fill", detail: "How each of Riverhead’s 22 election districts voted, from Supervisor to President.")
        ]),
        .init(title: "Candidates", routes: [
            .init(title: "2026 candidates", path: "/candidate-watch/", systemImage: "eye.fill", detail: "The candidates in the 2026 race, with their links and stated platforms."),
            .init(title: "Candidates’ proposals, costed", path: "/candidate-cost-benefit/", systemImage: "scale.3d", detail: "Each stated plank in the 2026 race for Supervisor, weighed for cost and benefit."),
            .init(title: "Running for Town office", path: "/run-for-office/", systemImage: "signature", detail: "Who can run, the seven Town seats on the November 2027 ballot, how many petition signatures are needed, and the steps and dates.")
        ]),
        .init(title: "Money and law", routes: [
            .init(title: "Campaign finance", path: "/campaign-finance/", systemImage: "dollarsign.circle.fill", detail: "What all 13 elected officials’ committees, both party committees and recent former Board members raised and owe, and which committees are open."),
            .init(title: "Donation map", path: "/donation-map/", systemImage: "mappin.and.ellipse", detail: "Where the itemized contributions to each official and party committee came from, by ZIP code."),
            .init(title: "Election law case", path: "/election-law-case/", systemImage: "scroll.fill", detail: "What the Town spent fighting New York’s even-year election law, and how the case ended.")
        ])
    ]

    private static let help: [BudgetLiveSection] = [
        .init(title: "New here", routes: [
            .init(title: "Start here", path: "/guide/", systemImage: "signpost.right.and.left.fill", detail: "A plain-English guide to every tool on the site, and a 30-second budget primer."),
            .init(title: "Guided tour", path: "/explore/", systemImage: "map.fill", detail: "A plain-English tour of where the Town’s money comes from, where it goes, and who decides."),
            .init(title: "Questions residents ask", path: "/answers/", systemImage: "questionmark.bubble.fill", detail: "Plain answers to the questions residents ask, each with the figure and the page that proves it."),
            .init(title: "Accessibility of this site", path: "/accessibility/", systemImage: "accessibility", detail: "What the website does to work for people with disabilities, and how to report something that does not work.")
        ]),
        .init(title: "Explained", routes: [
            .init(title: "Glossary of terms", path: "/glossary/", systemImage: "character.book.closed.fill", detail: "Plain-English meanings of the budget, tax, accounting, debt, pay and Town Board words used here."),
            .init(title: "How the Town’s books work", path: "/accounting-basics/", systemImage: "book.closed.fill", detail: "How funds, the bases of accounting and the five tiers of fund balance work, using the Town’s own audit."),
            .init(title: "Budget best practices (GFOA)", path: "/gfoa/", systemImage: "checkmark.seal.fill", detail: "This site scored against the Government Finance Officers Association’s budget presentation criteria.")
        ]),
        .init(title: "Sources and records", routes: [
            .init(title: "Original documents", path: "/sources/", systemImage: "books.vertical.fill", detail: "Every Town document behind the figures, with a link to the original."),
            .init(title: "Downloads", path: "/downloads/", systemImage: "arrow.down.doc.fill", detail: "CSV files of budgets, payroll, salaries, votes and annual-report results."),
            .init(title: "How to check a figure", path: "/evidence/", systemImage: "magnifyingglass.circle.fill", detail: "How the site labels and sources its figures, and how to trace a number back to its record."),
            .init(title: "Data quality and freshness", path: "/data-quality/", systemImage: "checkmark.circle.badge.questionmark", detail: "Which figures are official and which are calculated, and how current each source is."),
            .init(title: "Records the Town has not published", path: "/records/", systemImage: "tray.and.arrow.up.fill", detail: "Records this site could not find published, with a ready Freedom of Information Law request for each.")
        ]),
        .init(title: "Tools and rights", routes: [
            .init(title: "Fiscal impact statement helper", path: "/fiscal-impact-helper/", systemImage: "doc.text.fill", detail: "For Town staff: pick a department and up to ten journal entries, reconcile them, and print the Fiscal Impact Statement."),
            .init(title: "Resolution builder", path: "/resolution-builder/", systemImage: "doc.richtext", detail: "For Town staff: draft a Town Board resolution in the Town’s layout, with a budget table, checks and a printable copy."),
            .init(title: "Know your rights (ICE)", path: "/know-your-rights/", systemImage: "person.badge.shield.checkmark.fill", detail: "Your rights if immigration agents come to your home, workplace or car, and who to call."),
            .init(title: "Weather and warnings", path: "/weather/", systemImage: "cloud.sun.fill", detail: "What the National Weather Service says about Riverhead now: warnings first, then today, the week ahead and the water.")
        ])
    ]
}

/// Where a page opens: its native screen where the app has one, else the live
/// page inside the app.
@MainActor
@ViewBuilder
func parityDestination(for route: BudgetLiveRoute) -> some View {
    switch route.path {
    case "/tax-bill/":
        NativeTaxBillParityView()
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
    case "/workforce-by-title/":
        WorkforceByTitleView()
    case "/outliers/":
        NativeOutlierWatchView()
    case _ where BudgetLiveParityCatalog.isDrawn(route):
        WebPageScreen(BudgetLiveParityCatalog.dataName(route.path), prompt: searchPrompts[route.path])
    default:
        WebContentView(url: route.url, title: route.title)
    }
}

/// The long lists among the pages, which can be searched.
private let searchPrompts = [
    "/glossary/": "Find a term",
    "/sources/": "Find a source",
    "/contracts/": "Find a company, a service or a resolution"
]

/// One of the website's pages, by its address: `SitePage("/reserves/")`.
struct SitePage: View {
    private let path: String

    init(_ path: String) { self.path = path }

    var body: some View { parityDestination(for: BudgetLiveParityCatalog.route(at: path)) }
}

/// The nine topics, and a search across every page in them.
@MainActor
struct BudgetLiveParityView: View {
    @State private var searchText = ""

    private var query: String {
        searchText.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        List {
            if query.isEmpty {
                topics
            } else {
                results
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(RiverheadTheme.Surface.page.ignoresSafeArea())
        .navigationTitle("All topics")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $searchText, prompt: "Find a page")
    }

    @ViewBuilder
    private var topics: some View {
        Section {
            ForEach(BudgetLiveTopic.allCases) { topic in
                NavigationLink {
                    BudgetLiveTopicView(topic: topic)
                } label: {
                    topicRow(topic)
                }
            }
        }

        Section {
            NavigationLink {
                parityDestination(for: BudgetLiveParityCatalog.search)
            } label: {
                BudgetLiveRouteRow(route: BudgetLiveParityCatalog.search, topic: .help)
            }
        } footer: {
            Text("The field above finds a page by its name. This searches the records themselves.")
        }
    }

    @ViewBuilder
    private var results: some View {
        let matches = BudgetLiveParityCatalog.pages(matching: query)

        ForEach(matches) { match in
            Section {
                ForEach(match.routes) { route in
                    routeLink(route, topic: match.topic)
                }
            } header: {
                sectionHeader(match.topic.title, topic: match.topic)
            }
        }

        if matches.isEmpty {
            ContentUnavailableView.search(text: query)
        }
    }

    private func topicRow(_ topic: BudgetLiveTopic) -> some View {
        let count = BudgetLiveParityCatalog.routes(in: topic).count

        return HStack(spacing: 12) {
            BudgetLiveTopicIcon(systemImage: topic.systemImage, topic: topic)

            VStack(alignment: .leading, spacing: 2) {
                Text(topic.title)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(RiverheadTheme.textPrimary)
                Text(topic.hint)
                    .font(.footnote)
                    .foregroundStyle(RiverheadTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 8)

            Text("\(count)")
                .font(.subheadline)
                .foregroundStyle(RiverheadTheme.textSecondary)
                .monospacedDigit()
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(topic.title)
        .accessibilityValue("\(count) pages. \(topic.hint).")
    }
}

/// One topic: its pages under the website's headings.
@MainActor
struct BudgetLiveTopicView: View {
    let topic: BudgetLiveTopic

    var body: some View {
        List {
            Section {
                heading
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }

            ForEach(BudgetLiveParityCatalog.sections(in: topic)) { section in
                Section {
                    ForEach(section.routes) { route in
                        routeLink(route, topic: topic)
                    }
                } header: {
                    sectionHeader(section.title, topic: topic)
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(RiverheadTheme.Surface.page.ignoresSafeArea())
        .navigationTitle(topic.title)
        .navigationBarTitleDisplayMode(.inline)
    }

    /// The website's page header at phone size: the topic's colour, with the
    /// Town's outline behind the words.
    private var heading: some View {
        let shape = RoundedRectangle(cornerRadius: RiverheadTheme.Radius.card, style: .continuous)

        return VStack(alignment: .leading, spacing: 4) {
            Label(topic.title, systemImage: topic.systemImage)
                .font(.title2.weight(.bold))
                .foregroundStyle(topic.colors.ink)
            Text(topic.hint + ".")
                .font(.subheadline)
                .foregroundStyle(topic.colors.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(alignment: .trailing) {
            TownShape.outline
                .fill(topic.colors.line.opacity(0.55))
                .aspectRatio(TownShape.outline.aspectRatio, contentMode: .fit)
                .frame(maxWidth: 190)
                .offset(x: 26)
                .accessibilityHidden(true)
        }
        .background(topic.colors.band)
        .clipShape(shape)
        .overlay(shape.strokeBorder(topic.colors.line, lineWidth: 1))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }
}

/// A topic on the home screen: a tile in its own colour that opens its pages.
struct BudgetLiveTopicTile: View {
    let title: String
    let hint: String
    let systemImage: String
    let colors: BudgetLiveTopic.Colors

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: RiverheadTheme.Radius.card, style: .continuous)

        return VStack(alignment: .leading, spacing: 6) {
            Image(systemName: systemImage)
                .font(.title3.weight(.semibold))
                .foregroundStyle(colors.mark)
                .frame(height: 24)
                .accessibilityHidden(true)
            Text(title)
                .font(.headline)
                .foregroundStyle(colors.ink)
            Text(hint)
                .font(.footnote)
                .foregroundStyle(colors.ink)
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 124, maxHeight: .infinity, alignment: .topLeading)
        .background(colors.band, in: shape)
        .overlay(shape.strokeBorder(colors.line, lineWidth: 1))
        .contentShape(shape)
        .accessibilityElement(children: .combine)
    }
}

@MainActor
private func routeLink(_ route: BudgetLiveRoute, topic: BudgetLiveTopic) -> some View {
    NavigationLink {
        parityDestination(for: route)
    } label: {
        BudgetLiveRouteRow(route: route, topic: topic)
    }
}

/// A list's heading in the topic's colour, as written: grouped lists would
/// otherwise set it in capitals on older systems.
@MainActor
private func sectionHeader(_ title: String, topic: BudgetLiveTopic) -> some View {
    Text(title)
        .font(.subheadline.weight(.bold))
        .foregroundStyle(topic.colors.ink)
        .textCase(nil)
}

private struct BudgetLiveRouteRow: View {
    let route: BudgetLiveRoute
    let topic: BudgetLiveTopic

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            BudgetLiveTopicIcon(systemImage: route.systemImage, topic: topic)

            VStack(alignment: .leading, spacing: 3) {
                Text(route.title)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(RiverheadTheme.textPrimary)
                Text(route.detail)
                    .font(.footnote)
                    .foregroundStyle(RiverheadTheme.textSecondary)
            }
            .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.vertical, 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(route.title)
        .accessibilityValue(route.detail)
        .accessibilityHint(
            BudgetLiveParityCatalog.isNative(route)
            ? "Opens in the app."
            : "Opens the page from the website, inside the app."
        )
    }
}

#Preview {
    NavigationStack {
        BudgetLiveParityView()
            .environment(RBBudgetStore())
    }
}
