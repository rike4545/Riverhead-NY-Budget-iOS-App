//
//  WorkforceDashboardView.swift
//  Riverhead NY Budget App
//
//  How many people the Town has paid each year since 2018, what they were paid,
//  who left and who joined, and what members of the police and CSEA unions earned.
//
//  Every figure is worked out from the records behind Employees & Pay
//  (payroll-records.json), and people are followed by `PayrollRow.person`, so a
//  name the reports write two ways isn't one person leaving and another joining.
//
//  Swift 6 · iOS 17+
//

import SwiftUI
import Charts

// MARK: - Figures

struct WorkforceYear: Identifiable, Sendable {
    let year: Int
    let headcount: Int
    let average: Double
    let median: Double
    let gross: Double
    let regular: Double
    let overtime: Double
    /// Paid this year and not the one before, and the reverse. Zero in the first year, which has nothing to compare with.
    let joined: Int
    let left: Int

    var id: Int { year }
    var label: String { String(year) }
    var other: Double { gross - regular - overtime }
}

struct WorkforceUnion: Identifiable, Sendable {
    let code: String
    let name: String
    let members: Int
    let average: Double
    let median: Double
    /// Members paid in the first year on record, and how much the union's total pay has grown since.
    let membersAtFirst: Int
    let growth: Double

    var id: String { code }
}

struct WorkforcePolicePay: Sendable {
    struct Earner: Identifiable, Sendable {
        let name: String
        let gross: Double
        var id: String { name }
    }

    let year: Int
    let members: Int
    let withBasePay: Int
    /// Members paid more than half as much again on top of their base pay, and what that came to.
    let highPremium: Int
    let highPremiumTotal: Double
    let topEarners: [Earner]
}

struct WorkforceFigures: Sendable {
    let years: [WorkforceYear]
    let unions: [WorkforceUnion]
    let police: WorkforcePolicePay?

    static let current = WorkforceFigures(rows: PayrollData.rows)

    init(rows: [PayrollRow]) {
        let byYear = Dictionary(grouping: rows, by: \.y)
        var before: Set<String>?
        var years: [WorkforceYear] = []
        for year in byYear.keys.sorted() {
            let paid = byYear[year] ?? []
            let people = Set(paid.map(\.person))
            let gross = paid.reduce(0) { $0 + $1.g }
            years.append(WorkforceYear(
                year: year,
                headcount: people.count,
                average: gross / Double(max(people.count, 1)),
                median: Self.median(paid.map(\.g)),
                gross: gross,
                regular: paid.reduce(0) { $0 + $1.r },
                overtime: paid.reduce(0) { $0 + $1.o },
                joined: before.map { people.subtracting($0).count } ?? 0,
                left: before.map { $0.subtracting(people).count } ?? 0
            ))
            before = people
        }
        self.years = years

        let latest = years.last.flatMap { byYear[$0.year] } ?? []
        let first = years.first.flatMap { byYear[$0.year] } ?? []
        unions = [("PBA", "Police Benevolent Association"), ("SOA", "Superior Officers Association"), ("CSE", "CSEA")]
            .compactMap { code, name -> WorkforceUnion? in
                let now = latest.filter { $0.u == code }, then = first.filter { $0.u == code }
                let was = then.reduce(0) { $0 + $1.g }, total = now.reduce(0) { $0 + $1.g }
                guard !now.isEmpty, was > 0 else { return nil }
                return WorkforceUnion(
                    code: code, name: name, members: now.count, average: total / Double(now.count), median: Self.median(now.map(\.g)),
                    membersAtFirst: then.count, growth: total / was - 1
                )
            }

        let pba = latest.filter { $0.u == "PBA" }
        let base = pba.filter { $0.r > 0 }
        let high = base.filter { $0.g - $0.r > $0.r * 0.5 }
        police = pba.isEmpty ? nil : WorkforcePolicePay(
            year: years.last?.year ?? 0,
            members: pba.count,
            withBasePay: base.count,
            highPremium: high.count,
            highPremiumTotal: high.reduce(0) { $0 + $1.g - $1.r },
            topEarners: pba.sorted { $0.g > $1.g }.prefix(10).map { .init(name: $0.person, gross: $0.g) }
        )
    }

    private static func median(_ values: [Double]) -> Double {
        let sorted = values.sorted(), middle = sorted.count / 2
        guard !sorted.isEmpty else { return 0 }
        return sorted.count.isMultiple(of: 2) ? (sorted[middle - 1] + sorted[middle]) / 2 : sorted[middle]
    }
}

// MARK: - Screen

@MainActor
struct WorkforceDashboardView: View {
    private let figures = WorkforceFigures.current

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if let first = figures.years.first, let last = figures.years.last, first.year != last.year {
                    payrollSection(first, last)
                    headcountSection(first, last)
                    payPerPersonSection(last)
                    if let police = figures.police { policeSection(police) }
                    flowSection
                    unionSection(last)
                    Text("Source: the Town of Riverhead’s Gross Earnings reports for \(first.label) to \(last.label).")
                        .font(.caption)
                        .foregroundStyle(RiverheadTheme.textSecondary)
                } else {
                    ContentUnavailableView("The payroll records didn’t load", systemImage: "person.3", description: Text("They come with the app. Reinstalling it should bring them back."))
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 16)
            .padding(.bottom, 32)
        }
        .background(RiverheadTheme.Surface.page.ignoresSafeArea())
        .navigationTitle("Workforce Analytics")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func payrollSection(_ first: WorkforceYear, _ last: WorkforceYear) -> some View {
        let before = figures.years.dropLast().last ?? first
        return VStack(alignment: .leading, spacing: 12) {
            heading("What the Town has paid")

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 8), GridItem(.flexible(), spacing: 8)], spacing: 8) {
                analyticTile(label: "Total pay \(first.label)", value: millions(first.gross), icon: "dollarsign.circle")
                analyticTile(label: "Total pay \(last.label)", value: millions(last.gross), icon: "dollarsign.circle.fill")
                analyticTile(label: "Growth since \(first.label)", value: signedPercent(last.gross / first.gross - 1), icon: "chart.line.uptrend.xyaxis", accent: .inkOrange)
                analyticTile(label: "Change from \(before.label)", value: signedPercent(last.gross / before.gross - 1), icon: "arrow.up.right", accent: .inkRed)
            }

            note(unionGrowth(first, last))
        }
        .padding(14)
        .background(dashCard())
    }

    private func unionGrowth(_ first: WorkforceYear, _ last: WorkforceYear) -> String {
        let unions = figures.unions.map { "\($0.name): \(signedPercent($0.growth)), with \($0.membersAtFirst) members paid in \(first.label) and \($0.members) in \(last.label)." }
        return "By the union code in each year’s payroll report, total pay has changed this much since \(first.label). It counts more or fewer people as well as higher pay. \(unions.joined(separator: " "))"
    }

    private func headcountSection(_ first: WorkforceYear, _ last: WorkforceYear) -> some View {
        let change = last.headcount - first.headcount
        return VStack(alignment: .leading, spacing: 12) {
            heading("People paid each year")

            Chart(figures.years) { year in
                BarMark(x: .value("Year", year.label), y: .value("People paid", year.headcount))
                    .foregroundStyle(RiverheadTheme.accent)
                    .cornerRadius(4)
                    .annotation(position: .top) {
                        Text("\(year.headcount)")
                            .font(.system(.caption2, weight: .semibold))
                            .foregroundStyle(RiverheadTheme.textSecondary)
                    }
            }
            .frame(height: 160)
            .chartXAxis { AxisMarks { AxisValueLabel().foregroundStyle(RiverheadTheme.textSecondary) } }

            HStack(spacing: 8) {
                analyticTile(label: "Paid in \(first.label)", value: "\(first.headcount)", icon: "person.3")
                analyticTile(label: "Paid in \(last.label)", value: "\(last.headcount)", icon: "person.3.fill")
                analyticTile(label: "Change", value: change >= 0 ? "+\(change)" : "−\(-change)", icon: change >= 0 ? "arrow.up.right" : "arrow.down.right")
            }
            note("Everyone the Town paid during the year: full-time, part-time and seasonal.")
        }
        .padding(14)
        .background(dashCard())
    }

    private func payPerPersonSection(_ last: WorkforceYear) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            heading("Average and median pay")

            Chart(figures.years) { year in
                LineMark(x: .value("Year", year.label), y: .value("Average", year.average), series: .value("Series", "Average"))
                    .foregroundStyle(RiverheadTheme.accent)
                    .symbol(Circle().strokeBorder(lineWidth: 2))
                LineMark(x: .value("Year", year.label), y: .value("Median", year.median), series: .value("Series", "Median"))
                    .foregroundStyle(Color.inkOrange)
                    .symbol(Circle().strokeBorder(lineWidth: 2))
            }
            .frame(height: 160)
            .chartXAxis { AxisMarks { AxisValueLabel().foregroundStyle(RiverheadTheme.textSecondary) } }

            HStack(spacing: 14) {
                legendDot(color: RiverheadTheme.accent, label: "Average")
                legendDot(color: .inkOrange, label: "Median")
            }
            note("In \(last.label), the average (\(dollars(last.average))) is \(percent(last.average / last.median - 1)) above the median (\(dollars(last.median))), because the highest pay pulls it up. Half the people were paid more than the median and half less.")

            Text("What the pay was made of in \(last.label)")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(RiverheadTheme.textPrimary)
                .padding(.top, 4)
            Chart {
                BarMark(x: .value("Pay", last.regular), y: .value("Year", last.label)).foregroundStyle(RiverheadTheme.accent)
                BarMark(x: .value("Pay", last.overtime), y: .value("Year", last.label)).foregroundStyle(Color.inkOrange)
                BarMark(x: .value("Pay", last.other), y: .value("Year", last.label)).foregroundStyle(Color.inkBlue)
            }
            .chartXAxis(.hidden)
            .chartYAxis(.hidden)
            .frame(height: 28)
            .accessibilityHidden(true)
            HStack(spacing: 14) {
                legendDot(color: RiverheadTheme.accent, label: "Regular \(percent(last.regular / last.gross))")
                legendDot(color: .inkOrange, label: "Overtime \(percent(last.overtime / last.gross))")
                legendDot(color: .inkBlue, label: "Other \(percent(last.other / last.gross))")
            }
            note("Other pay is longevity, stipends, holiday and shift pay, retroactive pay and buy-outs of unused leave.")
        }
        .padding(14)
        .background(dashCard())
    }

    private func policeSection(_ pba: WorkforcePolicePay) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            heading("Police union pay in \(String(pba.year))")

            HStack(spacing: 8) {
                analyticTile(label: "PBA members", value: "\(pba.members)", icon: "shield.lefthalf.filled")
                analyticTile(label: "With base pay", value: "\(pba.withBasePay)", icon: "person.crop.circle.badge.checkmark")
                analyticTile(label: "Premium over 50%", value: "\(pba.highPremium)", icon: "exclamationmark.triangle.fill", accent: .inkOrange)
            }
            note("\(pba.highPremium) of the \(pba.withBasePay) members with base pay were paid more than half as much again on top of it: overtime, holiday pay, longevity, buy-outs and other extras. For them together that came to \(dollars(pba.highPremiumTotal)).")

            pbaBudgetImplicationCard(pba)

            VStack(spacing: 0) {
                HStack {
                    Text("Highest total pay").frame(maxWidth: .infinity, alignment: .leading)
                    Text("Total \(String(pba.year))")
                }
                .font(.caption2.weight(.bold))
                .foregroundStyle(RiverheadTheme.textSecondary)
                .padding(.bottom, 4)
                Divider()
                ForEach(pba.topEarners) { earner in
                    HStack {
                        Text(verbatim: earner.name)
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(RiverheadTheme.textPrimary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Text(dollars(earner.gross))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(RiverheadTheme.textPrimary)
                    }
                    .padding(.vertical, 5)
                }
            }
            NavigationLink {
                NativePayrollExplorerView()
            } label: {
                Label("Look someone up in Employees & Pay", systemImage: "magnifyingglass")
                    .font(.footnote.weight(.semibold))
            }
        }
        .padding(14)
        .background(dashCard())
    }

    private func pbaBudgetImplicationCard(_ pba: WorkforcePolicePay) -> some View {
        let policeRecord = DepartmentBudgetLensData.departmentRecords.first { $0.fundCode == "A01-3120" }
        let salaryBase = policeRecord?.salaryBase ?? 12_929_775.95
        let adoptedTotal = policeRecord?.adoptedTotal ?? 22_388_906
        let nonSalaryLayer = adoptedTotal - salaryBase
        let holidayPay2025 = 752_400.0
        let holidayPay2026 = 943_000.0
        let buyback2025 = 388_666.0
        let buyback2026 = 500_729.0
        let holidayGrowth = (holidayPay2026 - holidayPay2025) / holidayPay2025
        let buybackGrowth = (buyback2026 - buyback2025) / buyback2025
        let highPremiumShare = Double(pba.highPremium) / Double(max(pba.members, 1))

        return VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.subheadline)
                    .foregroundStyle(.inkOrange)

                VStack(alignment: .leading, spacing: 6) {
                    Text("2026 budget implication")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(RiverheadTheme.textPrimary)

                    Text("Police 3120 books \(holidayPay2026.formatted(.currency(code: "USD").precision(.fractionLength(0)))) for holiday pay, up \(holidayGrowth.formatted(.percent.precision(.fractionLength(0)))), and \(buyback2026.formatted(.currency(code: "USD").precision(.fractionLength(0)))) for health-insurance buy-back, up \(buybackGrowth.formatted(.percent.precision(.fractionLength(0)))). With \(highPremiumShare.formatted(.percent.precision(.fractionLength(0)))) of PBA members carrying premium pay above 50% of base in \(String(pba.year)), the \(salaryBase.formatted(.currency(code: "USD").precision(.fractionLength(1)))) salary base likely understates all-in police payroll pressure before benefits are added.")
                        .font(.caption)
                        .foregroundStyle(RiverheadTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)

                    Text("Accountability ask: break the \(nonSalaryLayer.formatted(.currency(code: "USD").precision(.fractionLength(1)))) non-salary layer into explicit overtime and premium-pay estimates, benefits, vehicle/equipment support, and other operating costs.")
                        .font(.caption)
                        .foregroundStyle(RiverheadTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .padding(12)
        .background(Color.inkOrange.opacity(0.10), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color.inkOrange.opacity(0.25), lineWidth: 1)
        )
    }

    private var flowSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            heading("Who joined and who left")

            Chart(figures.years.dropFirst()) { year in
                BarMark(x: .value("Year", year.label), y: .value("Joined", year.joined))
                    .foregroundStyle(Color.inkGreen)
                    .cornerRadius(4)
                BarMark(x: .value("Year", year.label), y: .value("Left", -year.left))
                    .foregroundStyle(Color.inkRed)
                    .cornerRadius(4)
            }
            .frame(height: 160)
            .chartXAxis { AxisMarks { AxisValueLabel().foregroundStyle(RiverheadTheme.textSecondary) } }

            HStack(spacing: 14) {
                legendDot(color: .inkGreen, label: "Joined")
                legendDot(color: .inkRed, label: "Left")
            }

            VStack(spacing: 0) {
                ForEach(figures.years.dropFirst()) { year in
                    let net = year.joined - year.left
                    HStack {
                        Text(year.label)
                            .font(.footnote.monospacedDigit().weight(.bold))
                            .foregroundStyle(RiverheadTheme.textPrimary)
                            .frame(width: 44, alignment: .leading)
                        Text("\(year.joined) joined").font(.caption).foregroundStyle(.inkGreen)
                        Spacer()
                        Text("\(year.left) left").font(.caption).foregroundStyle(.inkRed)
                        Spacer()
                        Text(net >= 0 ? "net +\(net)" : "net −\(-net)")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(RiverheadTheme.textPrimary)
                    }
                    .padding(.vertical, 5)
                    if year.id != figures.years.last?.id { Divider() }
                }
            }
            note("Someone “joined” if the Town paid them that year and not the year before, and “left” if it paid them the year before and not that year. Summer and seasonal staff are a large part of both.")
        }
        .padding(14)
        .background(dashCard())
    }

    private func unionSection(_ last: WorkforceYear) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            heading("Pay by union in \(last.label)")

            Chart(figures.unions) { union in
                BarMark(x: .value("Union", union.code == "CSE" ? "CSEA" : union.code), y: .value("Average pay", union.average))
                    .foregroundStyle(RiverheadTheme.accent)
                    .cornerRadius(4)
                    .annotation(position: .top) {
                        Text(dollars(union.average))
                            .font(.system(.caption2))
                            .foregroundStyle(RiverheadTheme.textSecondary)
                    }
            }
            .frame(height: 170)
            .chartXAxis { AxisMarks { AxisValueLabel().foregroundStyle(RiverheadTheme.textSecondary) } }

            VStack(spacing: 0) {
                ForEach(figures.unions) { union in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(union.name)
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(RiverheadTheme.textPrimary)
                        Text("\(union.members) members paid. Average \(dollars(union.average)), median \(dollars(union.median)).")
                            .font(.caption)
                            .foregroundStyle(RiverheadTheme.textSecondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 6)
                    if union.id != figures.unions.last?.id { Divider() }
                }
            }
        }
        .padding(14)
        .background(dashCard())
    }

    // MARK: - Helpers

    private func dollars(_ value: Double) -> String { value.formatted(.currency(code: "USD").precision(.fractionLength(0))) }
    private func millions(_ value: Double) -> String { "\((value / 1_000_000).formatted(.currency(code: "USD").precision(.fractionLength(1))))M" }
    private func percent(_ share: Double) -> String { share.formatted(.percent.precision(.fractionLength(0))) }
    private func signedPercent(_ share: Double) -> String { share.formatted(.percent.precision(.fractionLength(1)).sign(strategy: .always())) }

    private func heading(_ text: String) -> some View {
        Text(text)
            .font(.headline)
            .foregroundStyle(RiverheadTheme.textPrimary)
            .accessibilityAddTraits(.isHeader)
    }

    private func note(_ text: String) -> some View {
        Text(text)
            .font(.footnote)
            .foregroundStyle(RiverheadTheme.textSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    @ViewBuilder
    private func dashCard() -> some View {
        RoundedRectangle(cornerRadius: 16, style: .continuous)
            .fill(RiverheadTheme.Surface.card)
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .strokeBorder(RiverheadTheme.border)
            )
    }

    private func analyticTile(
        label: String, value: String, icon: String, accent: Color? = nil
    ) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(accent ?? RiverheadTheme.accent)
            Text(value)
                .font(.system(.footnote, design: .rounded).weight(.black))
                .foregroundStyle(accent ?? RiverheadTheme.textPrimary)
                .fontDesign(.monospaced)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(.system(.caption2).weight(.medium))
                .foregroundStyle(RiverheadTheme.textSecondary)
                .multilineTextAlignment(.center)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(RiverheadTheme.Surface.card.opacity(0.7))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(RiverheadTheme.border.opacity(0.25))
                )
        )
    }

    private func legendDot(color: Color, label: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(label)
                .font(.caption2)
                .foregroundStyle(RiverheadTheme.textSecondary)
        }
    }
}

#Preview {
    NavigationStack { WorkforceDashboardView() }
}
