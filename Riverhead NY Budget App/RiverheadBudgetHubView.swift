//
//  RiverheadBudgetHubView.swift
//  Riverhead NY Budget App
//
//  The Budget tab: the newest adopted budget at a glance, then every page the website has on the budget, the Town's
//  finances, its spending and its taxes, under the website's own headings. The figures are the budget books' own
//  (budget-stages.json and the adopted line file), bundled with the app.
//

import SwiftUI

struct RiverheadBudgetHubView: View {
    @Environment(RBBudgetStore.self) private var store

    private let year = BudgetStages.currentYear ?? 2027
    private let typical = TypicalTownTax.bundled

    var body: some View {
        PageScroll(
            "Riverhead’s Town budget",
            topic: .budget,
            intro: "What the \(String(year)) budget spends and raises, and what changed from \(String(year - 1)), from the Town’s own budget books.",
            plain: plain
        ) {
            figures
            stagesCard
            driversCard
            ForEach([BudgetLiveTopic.budget, .finances, .spending, .taxes]) { TopicPagesCard(topic: $0) }
            documentsCard
        }
    }

    private var plain: PlainEnglish? {
        guard let doc = BudgetStages.current, let town = doc.townWide else { return nil }
        let note = BudgetStages.adoptionNote(year).map { " The Town Board " + $0.replacingOccurrences(of: "adopted ", with: "adopted it on ") + "." } ?? ""
        let change = town.rate - town.priorRate
        return PlainEnglish(
            "Riverhead’s \(String(year)) budget is **\(dollars(doc.totals.appropriations))** across all funds, and **\(dollars(doc.totals.levy))** of it comes from property taxes.\(note)",
            tips: [
                ("Appropriations", "what the Town plans to spend, approved line by line."),
                ("Levy", "the part of the budget raised from property taxes."),
                ("Tax rate", "the Town-wide rate is \(town.rate.formatted(.number.precision(.fractionLength(3)))) per $1,000 of assessed value, \(change >= 0 ? "up" : "down") from \(town.priorRate.formatted(.number.precision(.fractionLength(3)))) the year before.")
            ]
        )
    }

    // MARK: At a glance

    private var figures: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 10, alignment: .top)], spacing: 10) {
            if let general = BudgetStages.current?.generalFund {
                let prior = BudgetStages.prior?.generalFund?.appropriations ?? 0
                FigureTile(
                    value: millions(general.appropriations),
                    label: "General Fund budget",
                    note: prior > 0 ? "Up \(percent((general.appropriations / prior - 1) * 100)) from \(String(year - 1))" : nil,
                    topic: .budget
                )
            }
            if let typical {
                FigureTile(value: dollars(typical.tax), label: "Town tax on a typical home", note: "\(signedDollars(typical.change)) from \(String(typical.priorYear))", topic: .taxes)
            }
            FigureTile(value: millions(store.estimatedFundBalance), label: "General Fund savings free for any use", note: "At the end of 2025, as audited", topic: .finances)
            if let town = BudgetStages.current?.townWide {
                FigureTile(value: percent((town.rate / town.priorRate - 1) * 100), label: "Rise in the Town-wide tax rate", note: "To \(town.rate.formatted(.number.precision(.fractionLength(3)))) per $1,000", topic: .taxes)
            }
        }
    }

    /// The budget at each stage the Town printed it.
    @ViewBuilder
    private var stagesCard: some View {
        let stages = BudgetStages.stages(year)
        if !stages.isEmpty {
            PageCard(title: "From proposal to adoption", subtitle: "Each stage is the Town’s own Summary page, across all funds.") {
                FigureTable(
                    columns: ["Stage", "Spending", "Levy"],
                    lines: stages.map { .init(name: $0.stage.label, values: [dollars($0.doc.totals.appropriations), dollars($0.doc.totals.levy)], isTotal: $0.stage == .adopted) }
                )
            }
        }
    }

    /// The General Fund's largest increases by kind of spending, from every account line of the adopted budget.
    @ViewBuilder
    private var driversCard: some View {
        let groups = BudgetLines.changeByGroup(fundCode: "A01")
        let up = groups.filter { $0.change > 0 }.prefix(3)
        if let most = up.first?.change, most > 0 {
            PageCard(title: "What pushed the \(String(year)) General Fund up", subtitle: "Each account line against \(String(year - 1)), grouped by kind of spending. Pay and benefits come back every year.") {
                ForEach(Array(up), id: \.group) { item in
                    BarRow(label: item.group.rawValue, value: "+" + dollars(item.change), share: item.change / most, color: RiverheadTheme.Series.gold)
                }
                if let cut = groups.filter({ $0.change < 0 }).min(by: { $0.change < $1.change }) {
                    SourceNote("The largest decrease: \(cut.group.rawValue.lowercased()), down \(dollars(abs(cut.change))).")
                }
            }
        }
    }

    // MARK: The books

    private var documentsCard: some View {
        PageCard(title: "The Town’s budget books") {
            VStack(spacing: 0) {
                book("2027 Adopted Budget", "https://www.townofriverheadny.gov/DocumentCenter/View/4170/2027-Adopted-Budget-PDF")
                Divider()
                book("2026 Adopted Budget", "https://www.townofriverheadny.gov/DocumentCenter/View/2967/2026-Adopted-Budget")
                Divider()
                book("2026 Budget Supplement", "https://www.townofriverheadny.gov/DocumentCenter/View/2780/2026-Budget-Supplement-PDF")
            }
        }
    }

    @ViewBuilder
    private func book(_ title: String, _ address: String) -> some View {
        if let url = URL(string: address) {
            Link(destination: url) { PageLinkLabel(title: title, detail: "PDF, on the Town’s website", symbol: "arrow.up.right") }
                .buttonStyle(.plain)
        }
    }

    /// "$71.9 million".
    private func millions(_ value: Double) -> String {
        "$" + (value / 1_000_000).formatted(.number.precision(.fractionLength(1))) + " million"
    }
}

#Preview {
    NavigationStack { RiverheadBudgetHubView() }
        .environment(RBBudgetStore())
}
