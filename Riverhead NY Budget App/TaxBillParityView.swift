//
//  TaxBillParityView.swift
//  Riverhead NY Budget App
//
//  The website's /tax-bill/ page: what one home pays the Town, year by year, and where a Town tax dollar goes. The rates
//  and levies are in the budget books' own Summary pages (budget-stages.json) and the median home is on the assessment roll
//  (assessment-roll-2026.json), both bundled, so the page needs no connection.
//

import SwiftUI

/// The website's tax-bill.json. The page only takes the ratio for homes from it, so it can open before this arrives.
struct TaxBillParityDocument: Decodable, Sendable {
    /// Absent from the canonical `tax-bill.json`; kept optional so a future
    /// ETL revision can add it without breaking this decoder.
    let schemaVersion: Int?
    let title: String
    let asOf: String
    let intro: String
    let rateSource: Source
    let rates2026: Rates
    let rates2025: Rates
    let equalization: Equalization
    /// The web page builds its levy-by-fund breakdown from `lib/all-funds`,
    /// not from this document, so the canonical file carries neither of these.
    /// Optional rather than required: a missing breakdown hides one card
    /// instead of failing the whole decode and dropping the screen to a web view.
    let levyFunds: [LevyFund]?
    let levyTotal: Double?

    struct Source: Decodable, Sendable {
        let title: String
        let url: String
        let note: String
    }

    struct Rates: Decodable, Sendable {
        let generalFund: Double
        let highway: Double
        let streetLighting: Double
        let totalTownWide: Double
    }

    struct Equalization: Decodable, Sendable {
        let residentialAssessmentRatio: Double
        let asOfYear: Int
        let source: String
        let note: String
    }

    struct LevyFund: Decodable, Identifiable, Sendable {
        let code: String
        let name: String
        let description: String
        let taxLevy2026: Double
        let source: String

        var id: String { code }
    }
}

/// The Town-wide rates per $1,000 of assessed value, for the newest adopted budget and the two years before it, and the tax
/// they make on one property. Worked out as the website does it (web/lib/town-tax.ts and tax-bill.ts).
struct TownTaxRates: Sendable {
    /// What the State has a town use to turn one home's market value into an assessed value: the residential assessment
    /// ratio on the 2025-26 rate sheet, as a percentage.
    static let homeRatio = 7.44

    struct Year: Identifiable, Sendable {
        let year: Int
        let generalFund: Double
        let highway: Double
        let streetLighting: Double
        let total: Double

        var id: Int { year }

        /// The Town taxes on a property with this assessed value, less what its exemptions take off for the Town.
        func taxes(assessed: Double, exempt: Double) -> Year {
            let thousands = max(assessed - exempt, 0) / 1_000
            return Year(year: year, generalFund: thousands * generalFund, highway: thousands * highway, streetLighting: thousands * streetLighting, total: thousands * total)
        }
    }

    /// Oldest first.
    let years: [Year]

    /// The year before last comes from last year's book, which restates it on the final assessment roll.
    static func make(year: Int, current: BudgetStageTownWide, prior: BudgetStageTownWide) -> TownTaxRates? {
        func rates(_ year: Int, _ book: BudgetStageTownWide, _ rate: (BudgetStageFundRate) -> Double, _ total: Double) -> Year? {
            guard let funds = book.fundRates, let general = funds["A01"], let highway = funds["DA1"], let lighting = funds["SL1"] else { return nil }
            return Year(year: year, generalFund: rate(general), highway: rate(highway), streetLighting: rate(lighting), total: total)
        }
        guard let last = rates(year, current, \.rate, current.rate), let before = rates(year - 1, prior, \.rate, prior.rate) else { return nil }
        return TownTaxRates(years: [rates(year - 2, prior, \.priorRate, prior.priorRate), before, last].compactMap { $0 })
    }

    static var bundled: TownTaxRates? {
        guard let year = BudgetStages.currentYear,
              let current = BudgetStages.doc(year, .adopted)?.townWide,
              let prior = BudgetStages.doc(year - 1, .adopted)?.townWide else { return nil }
        return make(year: year, current: current, prior: prior)
    }
}

@MainActor
struct NativeTaxBillParityView: View {
    private enum Known: String, CaseIterable, Identifiable {
        case assessed = "Its assessed value (on my tax bill)"
        case market = "Only its market value"
        var id: String { rawValue }
    }

    @State private var known: Known = .assessed
    @State private var assessed: Double
    @State private var market = 600_000.0
    @State private var exempt = 0.0
    @State private var bill = 0.0

    private let rates = TownTaxRates.bundled
    private let typical = TypicalTownTax.bundled
    /// What the whole 2026 roll is assessed at, as a percentage of market value.
    private let uniform = AssessmentRollSummary.bundled?.finalRoll.uniformPercent
    /// The State's residential ratio, until the website publishes a newer one.
    @State private var homeRatio = TownTaxRates.homeRatio

    init() {
        _assessed = State(initialValue: TypicalTownTax.bundled?.assessed ?? 45_000)
    }

    private static let countyTaxServices = "[Suffolk County Property Tax Services](https://suffolkcountyny.residentaccess.tylerapp.com/main/real-estate/)"

    private static func publishedRatio() async -> Double? {
        guard let (data, _) = try? await URLSession.shared.data(from: URL(string: "https://rike4545.github.io/Riverhead-NY-Budget-Web-App/data/tax-bill.json")!) else { return nil }
        return (try? JSONDecoder().decode(TaxBillParityDocument.self, from: data))?.equalization.residentialAssessmentRatio
    }

    private var effectiveAssessed: Double {
        known == .assessed ? assessed : market * homeRatio / 100
    }

    var body: some View {
        if let rates, rates.years.count >= 2 {
            page(rates)
                .task { if let newest = await Self.publishedRatio() { homeRatio = newest } }
        } else {
            WebContentView(url: URL(string: "https://rike4545.github.io/Riverhead-NY-Budget-Web-App/tax-bill/")!, title: "Your property taxes")
        }
    }

    private func page(_ rates: TownTaxRates) -> some View {
        let taxes = rates.years.map { $0.taxes(assessed: effectiveAssessed, exempt: exempt) }
        let now = taxes[taxes.count - 1], before = taxes[taxes.count - 2]
        return PageScroll(
            "My tax bill: what would I actually pay?",
            topic: .taxes,
            intro: "Estimate the Town’s portion of your property-tax bill at the adopted rates for \(rates.years.map { String($0.year) }.formatted(.list(type: .and))), from the Town’s own budget books. This covers only the Town: county, school, fire and library taxes are billed separately."
        ) {
            estimator(taxes, now: now, before: before)
            PlainEnglishCard(plain: plain, topic: .taxes)
            rateCard(rates)
            levyCard
            PageLinks("Follow your tax number into the record", paths: ["/taxpayer-impact/", "/compare/", "/funds/", "/analytics/", "/sources/"])
            sources
        }
    }

    // MARK: Your own bill

    private func estimator(_ taxes: [TownTaxRates.Year], now: TownTaxRates.Year, before: TownTaxRates.Year) -> some View {
        PageCard(title: "Estimate your Town taxes") {
            InfoBox("Get your own numbers first") {
                Text(markdown("Look up your property on \(Self.countyTaxServices) (it asks you to search by one field at a time). Copy your property’s assessed value, any Town exemptions and the bill’s total into the boxes below. Your paper bill or assessment notice has them too. What you type stays on this device."))
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("1. What do you know about your property?")
                    .font(.subheadline.bold())
                    .foregroundStyle(RiverheadTheme.title)
                ForEach(Known.allCases) { choice in
                    Button { known = choice } label: {
                        Text(choice.rawValue)
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(known == choice ? RiverheadTheme.onFill : .primary)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(known == choice ? RiverheadTheme.accent : RiverheadTheme.Surface.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(RiverheadTheme.softBorder, lineWidth: 1))
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(known == choice ? .isSelected : [])
                }
            }

            if known == .assessed {
                VStack(alignment: .leading, spacing: 8) {
                    DollarField(
                        label: "2. Assessed value",
                        value: $assessed,
                        hint: "Printed on your tax bill or assessment notice as “assessed value” or “total assessment.” In Riverhead it is a small number, usually $20,000 to $100,000, because the Town assesses at a fraction of market value.",
                        spoken: "Assessed value"
                    )
                    if let typical {
                        ChipButton("Use the median one-family home: \(dollars(typical.assessed))") { assessed = typical.assessed }
                    }
                }
            } else {
                DollarField(
                    label: "2. Market value",
                    value: $market,
                    hint: "Converted to an assessed value of about \(dollars(effectiveAssessed)) using the Town’s \(percent(homeRatio, digits: 2)) residential assessment ratio. This is an approximation; your bill’s assessed value gives an exact answer.",
                    spoken: "Market value"
                )
            }
            DollarField(
                label: "3. Exemptions that lower Town taxes (optional)",
                value: $exempt,
                hint: "The assessed value your bill exempts from the Town tax: veterans’, senior citizens’ or disability exemptions. Leave STAR out: it lowers school taxes only and does not change the Town portion.",
                spoken: "Exemptions that lower Town taxes, optional"
            )
            DollarField(
                label: "4. Your whole tax bill (optional)",
                value: $bill,
                hint: "The total of your \(String(before.year - 1))–\(String(before.year).suffix(2)) bill, the one that carries the \(String(before.year)) Town rates. With it, the result shows how much of your bill is Town tax. The rest goes to your school district, the County, and fire, library and other districts.",
                spoken: "Your whole tax bill, optional"
            )

            Divider()
            result(now: now, before: before)

            Text("Your Town taxes, year by year")
                .font(.subheadline.bold())
                .foregroundStyle(RiverheadTheme.title)
            let most = max(taxes.map(\.total).max() ?? 1, 1)
            ForEach(taxes) { year in
                BarRow(label: "\(String(year.year)) adopted", value: dollars(year.total), share: year.total / most, color: year.year == now.year ? RiverheadTheme.Series.gold : RiverheadTheme.Series.blue)
            }

            Text("By fund")
                .font(.subheadline.bold())
                .foregroundStyle(RiverheadTheme.title)
                .padding(.top, 4)
            FigureTable(columns: ["Fund", String(before.year), String(now.year), "Change"], lines: [
                fundLine("General Fund", before.generalFund, now.generalFund),
                fundLine("Highway Fund", before.highway, now.highway),
                fundLine("Street Lighting", before.streetLighting, now.streetLighting),
                fundLine("Town total", before.total, now.total, isTotal: true)
            ])
            SourceNote("Town taxes only, at the Town-wide rates. County, school district, fire, library and other special-district taxes are separate lines on your bill and are not estimated here.")
        }
    }

    private func result(now: TownTaxRates.Year, before: TownTaxRates.Year) -> some View {
        let change = now.total - before.total
        return VStack(alignment: .leading, spacing: 8) {
            Text("Town taxes at the \(String(now.year)) Adopted Budget rate")
                .font(.subheadline.bold())
                .foregroundStyle(RiverheadTheme.title)
            Text(dollars(now.total))
                .font(.largeTitle.bold())
                .monospacedDigit()
                .foregroundStyle(RiverheadTheme.title)
            Text(markdown("That is \(change >= 0 ? "up" : "down") **\(dollars(abs(change)))**\(before.total > 0 ? " (\(percent(change / before.total * 100)))" : "") from \(String(before.year)), or about \(dollars(now.total / 12)) a month. This is an illustrative estimate: it applies the adopted rate to your inputs, and it is not a tax bill."))
                .font(.subheadline)
                .foregroundStyle(RiverheadTheme.textBody)
            if bill > 0 {
                if bill >= before.total {
                    Text(markdown("Of your \(dollars(bill)) bill, about **\(dollars(before.total))** (\(percent(before.total / bill * 100, digits: 0))) is Town tax at the \(String(before.year)) rates. The other \(dollars(bill - before.total)) goes to your school district, the County and your special districts."))
                        .font(.subheadline)
                        .foregroundStyle(RiverheadTheme.textBody)
                    BarRow(label: "Town", value: percent(before.total / bill * 100, digits: 0), share: before.total / bill, note: "The rest of the bar is school, County and districts.")
                } else {
                    Label("The bill total you entered is less than the Town tax estimated from your assessed value, so one of them is likely off. Check the assessed value and exemptions against the bill.", systemImage: "exclamationmark.triangle")
                        .font(.subheadline)
                        .foregroundStyle(.inkOrange)
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(BudgetLiveTopic.taxes.colors.band, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(BudgetLiveTopic.taxes.colors.line, lineWidth: 1))
    }

    private func fundLine(_ name: String, _ before: Double, _ now: Double, isTotal: Bool = false) -> FigureTable.Line {
        .init(name: name, values: [dollars(before), dollars(now), signedDollars(now - before)], isTotal: isTotal)
    }

    // MARK: What it means

    private var plain: PlainEnglish {
        var tips: [(label: String, text: String)] = []
        if let typical, let uniform {
            tips.append(("Assessed value, not market value", "Riverhead assesses property at a small fraction of market value, \(percent(uniform, digits: 2)) on the 2026 roll. The median one-family home is assessed at about \(dollars(typical.assessed)), which stands for a market value of about \(dollars(typical.market))."))
        }
        tips.append(("Town portion only", "County, school, fire and library taxes are separate lines on your bill."))
        tips.append(("STAR", "STAR lowers school taxes only. It does not change the Town portion, so this calculator does not ask for it."))
        return PlainEnglish("The estimate above applies each year’s rate to the assessed value from your tax bill. The rates are the ones the Town Board adopted.", tips: tips)
    }

    // MARK: The rate

    @ViewBuilder
    private func rateCard(_ rates: TownTaxRates) -> some View {
        let now = rates.years[rates.years.count - 1], before = rates.years[rates.years.count - 2], change = now.total - before.total
        PageCard(title: "The Town-wide tax rate, per $1,000 of assessed value") {
            Text(markdown("The \(String(now.year)) Adopted Budget sets the rate at **\(rate(now.total))**, \(change >= 0 ? "up" : "down") \(rate(abs(change))) (\(percent(change / before.total * 100))) from \(String(before.year)). Your own bill also depends on your assessment and on the other districts you pay into."))
                .font(.subheadline)
                .foregroundStyle(RiverheadTheme.textBody)
                .fixedSize(horizontal: false, vertical: true)
            FigureTable(columns: ["Budget", "Rate per $1,000"], lines: rateLines(rates))
        }
    }

    /// Each adopted year, and every stage of the newest one.
    private func rateLines(_ rates: TownTaxRates) -> [FigureTable.Line] {
        let now = rates.years[rates.years.count - 1].year
        let earlier = rates.years.dropLast().map { FigureTable.Line(name: "\(String($0.year)) Adopted", values: [rate($0.total)]) }
        let stages = BudgetStages.stages(now).compactMap { stage, doc in
            doc.townWide.map { FigureTable.Line(name: "\(String(now)) \(stage.label)", values: [rate($0.rate)], isTotal: stage == .adopted) }
        }
        return earlier + stages
    }

    private func rate(_ value: Double) -> String {
        value.formatted(.number.precision(.fractionLength(3)))
    }

    // MARK: Where the levy goes

    @ViewBuilder
    private var levyCard: some View {
        if let doc = BudgetStages.current, let year = BudgetStages.currentYear {
            let onEveryBill = ["A01", "DA1", "SL1"]
            let levies = doc.fundsByCode.compactMap { code, fund in fund.levy.flatMap { $0 > 0 ? (code: code, name: fund.name, levy: $0) : nil } }
            let total = levies.reduce(0) { $0 + $1.levy }
            let districts = levies.filter { !onEveryBill.contains($0.code) }.sorted { $0.levy > $1.levy }
            let general = levies.first { $0.code == "A01" }?.levy ?? 0
            if total > 0, general > 0 {
                PageCard(
                    title: "\(Int((general / total * 100).rounded()))¢ of every Town levy dollar goes to the General Fund",
                    subtitle: "How the Town’s \(String(year)) property-tax levy, \(dollars(total)), divides by fund. The first three are on every Town tax bill. This is the Town’s share only, not your whole tax bill."
                ) {
                    BarRow(label: "General Fund", value: percent(general / total * 100), share: general / total, color: RiverheadTheme.Series.blue, note: "\(dollars(general)). Police, the Justice Court, parks, Town Hall and most other services")
                    if let highway = levies.first(where: { $0.code == "DA1" })?.levy {
                        BarRow(label: "Highway Fund", value: percent(highway / total * 100), share: highway / total, color: RiverheadTheme.Series.gold, note: "\(dollars(highway)). Repair and maintenance of Town roads")
                    }
                    if let lighting = levies.first(where: { $0.code == "SL1" })?.levy {
                        BarRow(label: "Street Lighting District", value: percent(lighting / total * 100), share: lighting / total, color: RiverheadTheme.Series.indigo, note: "\(dollars(lighting)). Traffic and street lights")
                    }
                    let rest = districts.reduce(0) { $0 + $1.levy }
                    if rest > 0 {
                        BarRow(
                            label: "\(districts.count) special districts",
                            value: percent(rest / total * 100),
                            share: rest / total,
                            color: RiverheadTheme.Series.teal,
                            note: "\(dollars(rest)). \(districts.map { $0.name.replacingOccurrences(of: " District", with: "") }.formatted(.list(type: .and))): each taxes only the property inside it"
                        )
                    }
                    DisclosureGroup("Show the numbers") {
                        FigureTable(
                            columns: ["Fund", "Levy", "Share"],
                            lines: levies.sorted { $0.levy > $1.levy }.map { .init(name: $0.name, values: [dollars($0.levy), percent($0.levy / total * 100)]) }
                                + [.init(name: "Total", values: [dollars(total), "100%"], isTotal: true)]
                        )
                        .padding(.top, 8)
                    }
                    .font(.subheadline.weight(.semibold))
                }
            }
        }
    }

    @ViewBuilder
    private var sources: some View {
        if let book = BudgetStages.current?.source {
            SourceNote("Source: [\(book.title)](\(book.url)), and the 2026 final assessment roll. Shares of the levy are calculated here. To look up your own bill, use \(Self.countyTaxServices), run by Suffolk County.")
        }
    }
}

#Preview {
    NavigationStack { NativeTaxBillParityView() }
}
