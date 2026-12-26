//
//  ProgramBudgetParityView.swift
//  Riverhead NY Budget App
//
//  Native counterpart to Riverhead Budget Live /programs/.
//
//  The allocation math remains owned by web/lib/programs.ts. The web build
//  publishes its computed result at /data/programs.json; this view only decodes
//  and presents that canonical contract. If the data contract is not deployed
//  yet or cannot be loaded, the existing live web page is used automatically so
//  parity access never regresses.
//

import SwiftUI
import Charts
import Foundation

struct ProgramBudgetParityDocument: Decodable, Sendable {
    struct Source: Decodable, Sendable {
        let title: String
        let detail: String
        let url: String
    }

    struct Census: Decodable, Sendable {
        let dataset: String
        let source: Source
        let population: Double
        /// Where the resident count comes from, which is a different Census
        /// product from the survey the household figures come from — the web
        /// page says so and this app was not. Optional because the copy
        /// bundled for offline use predates the field.
        let populationSource: String?
        let households: Double
        let householdsMoe: Double
        let medianHouseholdIncome: Double
    }

    struct Department: Decodable, Identifiable, Sendable {
        let fund: String
        let code: String
        let name: String
        let amount: Double

        var id: String { "\(fund)-\(code)-\(name)" }
    }

    /// Deliberately not Identifiable: the name is not an identity. Riverhead runs
    /// two sewer districts and both file a line called "Sewer Rents", so keying a
    /// ForEach on the name renders one and silently drops $839,757 of the other.
    struct Revenue: Decodable, Sendable {
        let name: String
        let amount: Double
    }

    struct Program: Decodable, Identifiable, Sendable {
        let key: String
        let name: String
        let plain: String
        let narrative: String
        let buys: [String]
        let direct: Double
        let benefits: Double
        let fullCost: Double
        let earned: Double
        let net: Double
        let recoveryPct: Double
        let netPerResident: Double
        let netPerHousehold: Double
        let staff: Int
        let departments: [Department]
        let topRevenues: [Revenue]

        var id: String { key }
    }

    struct Totals: Decodable, Sendable {
        let direct: Double
        let benefits: Double
        let fullCost: Double
        let earned: Double
        let net: Double
        let staff: Int
        let debtService: Double
        /// A column the web page's totals table carries and this app did not.
        /// Optional because the bundled offline copy predates it.
        let setAside: Double?
        let contingency: Double
        let interfundTransfers: Double
        let townwideRevenue: Double
        let grandTotal: Double
        let appropriations: Double
    }

    struct PerResident: Decodable, Sendable {
        let programs: Double
        let debtService: Double
        let everything: Double
    }

    struct PerHousehold: Decodable, Sendable {
        let programs: Double
        let debtService: Double
        let everything: Double
        let shareOfMedianIncome: Double
    }

    struct Reconciliation: Decodable, Sendable {
        let computed: Double
        let appropriations: Double
        let variance: Double
    }

    struct Method: Decodable, Identifiable, Sendable {
        let title: String
        let body: String

        var id: String { title }
    }

    struct Limitation: Decodable, Sendable {
        let title: String
        let body: String
    }

    struct Diagnostics: Decodable, Sendable {
        let unmappedPayrollDepartments: [String]
    }

    /// One budget year in the published series. The web page shows all of them
    /// as a table; this app was showing only the latest, so four years of
    /// published history were not reaching anyone.
    struct Year: Decodable, Identifiable, Sendable {
        /// Deliberately lighter than the top-level `Program`: the per-year
        /// entries carry no narrative, departments or revenues, so decoding
        /// them as `Program` would throw on every year.
        struct ProgramSummary: Decodable, Identifiable, Sendable {
            let key: String
            let name: String
            let direct: Double
            let benefits: Double
            let fullCost: Double
            let earned: Double
            let net: Double
            let recoveryPct: Double
            let netPerResident: Double
            let netPerHousehold: Double
            let staff: Int

            var id: String { key }
        }

        struct Citation: Decodable, Sendable {
            let title: String
            let url: String
        }

        struct Sources: Decodable, Sendable {
            let supplement: Citation
            let summary: Citation
        }

        /// The per-year totals carry no contingency line, so this is its own
        /// type rather than a weakened version of the document's `Totals`.
        struct YearTotals: Decodable, Sendable {
            let direct: Double
            let benefits: Double
            let fullCost: Double
            let earned: Double
            let net: Double
            let staff: Int
            let debtService: Double
            let setAside: Double
            let interfundTransfers: Double
            let townwideRevenue: Double
            let grandTotal: Double
            let appropriations: Double
        }

        let year: Int
        /// "adopted" or "tentative". The label already carries "proposed" for
        /// a tentative year, so this is what a reader should be told the
        /// figure's standing is.
        let stage: String
        let label: String
        let sources: Sources
        let staffYear: Int
        let totals: YearTotals
        let perResident: PerResident
        let perHousehold: PerHousehold
        let reconciliation: Reconciliation
        let programs: [ProgramSummary]

        var id: Int { year }
        /// A Preliminary the Board adopted unchanged is published with stage "preliminary"
        /// and the label "2027 adopted"; the label is what decides.
        var isProposed: Bool { stage != "adopted" && !label.lowercased().contains("adopted") }
    }

    let schemaVersion: Int
    let source: Source
    let payrollYear: Int
    let census: Census
    let programs: [Program]
    let totals: Totals
    let perResident: PerResident
    let perHousehold: PerHousehold
    let reconciliation: Reconciliation
    let method: [Method]
    let notCovered: Limitation
    /// Optional because the bundled offline copy predates the series.
    let years: [Year]?
    let diagnostics: Diagnostics
}

/// Internal rather than private so the contract tests can decode the same
/// bundled file through the same code path the app uses.
enum ProgramBudgetParityClient {
    static let dataURL = URL(string: "https://rike4545.github.io/Riverhead-NY-Budget-Web-App/data/programs.json")!
    static let livePageURL = URL(string: "https://rike4545.github.io/Riverhead-NY-Budget-Web-App/programs/")!

    /// The same contract, shipped in the bundle by this app. Reached when the
    /// network copy cannot be, so the parity route degrades to offline-native
    /// rather than straight to a web page that needs the network anyway.
    static func bundled() -> ProgramBudgetParityDocument? {
        guard let url = Bundle.main.url(forResource: "programs", withExtension: "json"),
              let data = try? Data(contentsOf: url)
        else { return nil }
        return try? JSONDecoder().decode(ProgramBudgetParityDocument.self, from: data)
    }

    static func load() async throws -> ProgramBudgetParityDocument {
        var request = URLRequest(url: dataURL)
        request.cachePolicy = .returnCacheDataElseLoad
        request.timeoutInterval = 20

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse,
              (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return try JSONDecoder().decode(ProgramBudgetParityDocument.self, from: data)
    }
}

@MainActor
struct NativeProgramBudgetView: View {
    @State private var document: ProgramBudgetParityDocument?
    @State private var isLoading = false
    @State private var didLoad = false
    @State private var useWebFallback = false
    @State private var isShowingBundledCopy = false

    var body: some View {
        Group {
            if useWebFallback {
                WebContentView(url: ProgramBudgetParityClient.livePageURL, title: "Program Budget")
            } else if let document {
                nativeContent(document)
            } else {
                ProgressView("Loading program budget…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .task { await loadIfNeeded() }
        .refreshable {
            guard !useWebFallback else { return }
            await load(force: true)
        }
    }

    private func nativeContent(_ document: ProgramBudgetParityDocument) -> some View {
        PageScroll(
            "Spending by service",
            topic: .spending,
            introWords: AttributedString("The Town’s budget regrouped into what it does: each service with its pay, benefits and other costs, and how much of it fees pay for."),
            isLong: true
        ) {
                if isShowingBundledCopy {
                    Label(
                        "Offline copy shipped with the app. Pull to refresh for the published figures.",
                        systemImage: "wifi.slash"
                    )
                    .font(.footnote)
                    .foregroundStyle(.muted)
                    .fixedSize(horizontal: false, vertical: true)
                }
                overviewCard(document)
                programCostChart(document)
                ForEach(document.programs) { program in
                    NavigationLink {
                        ProgramBudgetDetailView(program: program, payrollYear: document.payrollYear)
                    } label: {
                        programRow(program)
                    }
                    .buttonStyle(.plain)
                }
                scaleCard(document)
                if let years = document.years, !years.isEmpty {
                    yearSeriesCard(years)
                }
                reconciliationCard(document)
                limitationCard(document)
                methodCard(document)
                sourceCard(document)
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Link(destination: ProgramBudgetParityClient.livePageURL) {
                    Image(systemName: "safari")
                }
                .accessibilityLabel("Open Program Budget on the web")
            }
        }
    }

    /// The newest adopted year in the series when it is newer than the itemized headline year
    /// (2027, adopted November 17, 2026), else nil.
    private func newerAdoptedYear(_ document: ProgramBudgetParityDocument) -> ProgramBudgetParityDocument.Year? {
        guard let years = document.years,
              let headline = years.filter({ $0.stage == "adopted" }).map(\.year).max(),
              let newest = years.filter({ !$0.isProposed }).max(by: { $0.year < $1.year }),
              newest.year > headline else { return nil }
        return newest
    }

    private func overviewCard(_ document: ProgramBudgetParityDocument) -> some View {
        if let newer = newerAdoptedYear(document) {
            return AnyView(newerOverviewCard(newer, headlineCount: document.programs.count))
        }
        return AnyView(itemizedOverviewCard(document))
    }

    private func newerOverviewCard(_ year: ProgramBudgetParityDocument.Year, headlineCount: Int) -> some View {
        let recoveryPct = year.totals.fullCost > 0 ? year.totals.earned / year.totals.fullCost * 100 : 0
        return VStack(alignment: .leading, spacing: 12) {
            Text("What the Town does, and what it costs")
                .font(.title2.bold())
                .foregroundStyle(RiverheadTheme.textPrimary)
                .accessibilityAddTraits(.isHeader)

            Text("The \(String(year.year)) Adopted Budget (the Preliminary, which the Town Board adopted unchanged on November 17, 2026), regrouped into seven services using New York's own municipal function codes. Benefits are allocated back to the services whose employees earned them, and user fees are shown against the services that collect them. The service cards further down itemize \(String(year.year - 1)), the newest year with departments and revenues listed; staff counts are the \(String(year.staffYear)) payroll.")
                .font(.subheadline)
                .foregroundStyle(.muted)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 145), spacing: 10)], spacing: 10) {
                programStat("Cost of services", moneyShortProgram(year.totals.fullCost), "\(year.programs.count) programs")
                programStat("Earned back", moneyShortProgram(year.totals.earned), "\(String(format: "%.0f", recoveryPct))% recovery")
                programStat("Not covered by fees", moneyShortProgram(year.totals.net), "taxes + general revenue")
                programStat("Per resident", moneyProgram(year.perResident.everything), "all in")
                programStat("Per household", moneyProgram(year.perHousehold.everything), "scale, not a tax bill")
            }
        }
        .programParityCard()
    }

    private func itemizedOverviewCard(_ document: ProgramBudgetParityDocument) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("What the Town does, and what it costs")
                .font(.title2.bold())
                .foregroundStyle(RiverheadTheme.textPrimary)
                .accessibilityAddTraits(.isHeader)

            Text("The 2026 Adopted Budget, the newest line-by-line record on file, regrouped into seven services using New York's own municipal function codes. Benefits are allocated back to the services whose employees earned them, and user fees are shown against the services that collect them.")
                .font(.subheadline)
                .foregroundStyle(.muted)

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 145), spacing: 10)], spacing: 10) {
                programStat("Cost of services", moneyShortProgram(document.totals.fullCost), "\(document.programs.count) programs")
                programStat("Earned back", moneyShortProgram(document.totals.earned), "\(String(format: "%.0f", recovery(document)))% recovery")
                programStat("Not covered by fees", moneyShortProgram(document.totals.net), "taxes + general revenue")
                programStat("Per resident", moneyProgram(document.perResident.everything), "all in")
                programStat("Per household", moneyProgram(document.perHousehold.everything), "scale, not a tax bill")
            }
        }
        .programParityCard()
    }

    private func programCostChart(_ document: ProgramBudgetParityDocument) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Full cost by service")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)

            Text("Department appropriations plus pension, health insurance, payroll taxes, and other allocated benefits\(newerAdoptedYear(document).map { ", in the \(String($0.year)) Adopted Budget" } ?? "").")
                .font(.footnote)
                .foregroundStyle(.muted)

            Chart(chartRows(document), id: \.name) { program in
                BarMark(
                    x: .value("Full cost", program.fullCost),
                    y: .value("Program", shortProgramName(program.name))
                )
                .foregroundStyle(RiverheadTheme.accent.gradient)
                .annotation(position: .trailing) {
                    Text(moneyShortProgram(program.fullCost))
                        .font(.footnote.monospacedDigit())
                        .foregroundStyle(.muted)
                }
            }
            .chartXAxis {
                AxisMarks(position: .bottom) { value in
                    AxisGridLine()
                    AxisTick()
                    AxisValueLabel {
                        if let number = value.as(Double.self) {
                            Text(moneyShortProgram(number))
                        }
                    }
                }
            }
            .frame(height: 310)
        }
        .programParityCard()
    }

    /// The chart's rows: the newer adopted year's services when there is one, else the itemized year's.
    private func chartRows(_ document: ProgramBudgetParityDocument) -> [(name: String, fullCost: Double)] {
        if let newer = newerAdoptedYear(document) {
            return newer.programs.map { ($0.name, $0.fullCost) }
        }
        return document.programs.map { ($0.name, $0.fullCost) }
    }

    private func programRow(_ program: ProgramBudgetParityDocument.Program) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 3) {
                    Text(program.name)
                        .font(.headline)
                        .foregroundStyle(RiverheadTheme.textPrimary)
                    Text("NY function \(program.key)000s • \(program.departments.count) departments")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.muted)
                }
                Spacer(minLength: 10)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.bold))
                    .foregroundStyle(.muted)
            }

            Text(program.plain)
                .font(.subheadline)
                .foregroundStyle(RiverheadTheme.textSecondary)

            HStack(spacing: 14) {
                compactValue("Full cost", program.fullCost)
                compactValue("Earned", program.earned)
                compactValue("Net", program.net)
            }

            VStack(alignment: .leading, spacing: 4) {
                ProgressView(value: min(max(program.recoveryPct / 100, 0), 1))
                    .tint(RiverheadTheme.brandTeal)
                Text("\(String(format: "%.0f", program.recoveryPct))% recovered from service/user revenue • \(moneyProgram(program.netPerResident)) net per resident")
                    .font(.footnote)
                    .foregroundStyle(.muted)
            }
        }
        .programParityCard()
    }

    private func scaleCard(_ document: ProgramBudgetParityDocument) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Scale per person and household")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)

            Text("Riverhead has about \(Int(document.census.population).formatted()) residents in \(Int(document.census.households).formatted()) households. Per-household figures describe the scale of Town government; they are not an individual parcel's property-tax bill.")
                .font(.subheadline)
                .foregroundStyle(.muted)

            VStack(spacing: 7) {
                programKeyValue("Services / resident", moneyProgram(document.perResident.programs))
                programKeyValue("Services / household", moneyProgram(document.perHousehold.programs))
                programKeyValue("Debt service / household", moneyProgram(document.perHousehold.debtService))
                programKeyValue("All in / household", moneyProgram(document.perHousehold.everything))
                programKeyValue("Share of median household income", String(format: "%.1f%%", document.perHousehold.shareOfMedianIncome))
            }

            VStack(alignment: .leading, spacing: 3) {
                if let populationSource = document.census.populationSource {
                    Text(verbatim: "Residents: \(populationSource)")
                }
                Text(verbatim: "Households and income: \(document.census.source.title)")
            }
            .font(.footnote)
            .foregroundStyle(.muted)
            .fixedSize(horizontal: false, vertical: true)
        }
        .programParityCard()
    }

    @ViewBuilder
    private func yearSeriesCard(_ years: [ProgramBudgetParityDocument.Year]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Year by year")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)

            Text("The published series, newest first. A proposed year is a tentative budget, not an adopted one.")
                .font(.subheadline)
                .foregroundStyle(.muted)
                .fixedSize(horizontal: false, vertical: true)

            ForEach(years.sorted { $0.year > $1.year }) { year in
                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(verbatim: year.label)
                            .font(.subheadline.weight(.semibold))
                        if year.isProposed {
                            Text("proposed")
                                .font(.footnote.weight(.semibold))
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2)
                                .background(RiverheadTheme.brandGold.opacity(0.18), in: Capsule())
                        }
                        Spacer()
                        Text(verbatim: moneyShortProgram(year.totals.appropriations))
                            .font(.subheadline.weight(.semibold))
                            .monospacedDigit()
                    }

                    VStack(spacing: 5) {
                        programKeyValue("Cost of services", moneyProgram(year.totals.fullCost))
                        programKeyValue("Debt service", moneyProgram(year.totals.debtService))
                        programKeyValue("Set-aside", moneyProgram(year.totals.setAside))
                        programKeyValue("Interfund transfers", moneyProgram(year.totals.interfundTransfers))
                        programKeyValue("Staff", "\(year.totals.staff)")
                        programKeyValue("Not covered by fees / resident", moneyProgram(year.perResident.programs))
                    }
                }
                .padding(.vertical, 4)

                if year.year != years.map(\.year).min() {
                    Divider()
                }
            }
        }
        .programParityCard()
    }

    private func reconciliationCard(_ document: ProgramBudgetParityDocument) -> some View {
        let reconciles = abs(document.reconciliation.variance) < 0.5

        return VStack(alignment: .leading, spacing: 8) {
            Label(
                reconciles ? "Reconciles to the adopted budget" : "Reconciliation variance",
                systemImage: reconciles ? "checkmark.seal.fill" : "exclamationmark.triangle.fill"
            )
            .font(.headline)
            .foregroundStyle(reconciles ? .inkGreen : .inkOrange)

            Text("Programs + debt service + contingency + interfund transfers = \(moneyProgram(document.reconciliation.computed)), against \(moneyProgram(document.reconciliation.appropriations)) in adopted appropriations.")
                .font(.subheadline)
                .foregroundStyle(.muted)

            VStack(spacing: 7) {
                programKeyValue("Debt service", moneyProgram(document.totals.debtService))
                if let setAside = document.totals.setAside {
                    programKeyValue("Set-aside", moneyProgram(setAside))
                }
                programKeyValue("Interfund transfers", moneyProgram(document.totals.interfundTransfers))
                programKeyValue("Variance", moneyProgram(document.reconciliation.variance))
            }
        }
        .programParityCard()
    }

    private func limitationCard(_ document: ProgramBudgetParityDocument) -> some View {
        VStack(alignment: .leading, spacing: 7) {
            Label(document.notCovered.title, systemImage: "exclamationmark.bubble.fill")
                .font(.headline)
                .foregroundStyle(.inkOrange)
            Text(document.notCovered.body)
                .font(.subheadline)
                .foregroundStyle(.muted)
        }
        .programParityCard()
    }

    private func methodCard(_ document: ProgramBudgetParityDocument) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("How this was built")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)

            ForEach(Array(document.method.enumerated()), id: \.element.id) { index, item in
                DisclosureGroup {
                    Text(item.body)
                        .font(.footnote)
                        .foregroundStyle(.muted)
                        .padding(.top, 5)
                } label: {
                    HStack(alignment: .firstTextBaseline, spacing: 8) {
                        Text("\(index + 1)")
                            .font(.footnote.monospacedDigit().bold())
                            .foregroundStyle(RiverheadTheme.accent)
                        Text(item.title)
                            .font(.subheadline.weight(.semibold))
                    }
                }
                if index != document.method.indices.last {
                    Divider().opacity(0.3)
                }
            }
        }
        .programParityCard()
    }

    private func sourceCard(_ document: ProgramBudgetParityDocument) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Canonical source", systemImage: "checkmark.seal.fill")
                .font(.footnote.weight(.bold))
                .foregroundStyle(RiverheadTheme.accent)
            Text(document.source.title)
                .font(.footnote.weight(.semibold))
            Text(document.source.detail)
                .font(.footnote)
                .foregroundStyle(.muted)
            Text("Payroll headcount year: \(document.payrollYear) • Contract schema v\(document.schemaVersion)")
                .font(.footnote)
                .foregroundStyle(.muted)
            if !document.diagnostics.unmappedPayrollDepartments.isEmpty {
                Text("Data diagnostic: \(document.diagnostics.unmappedPayrollDepartments.count) payroll departments are not mapped to a program.")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.inkOrange)
            }
        }
        .programParityCard()
    }

    private func programStat(_ label: String, _ value: String, _ note: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(label)
                .font(.footnote.weight(.bold))
                .foregroundStyle(.muted)
            Text(value)
                .font(.headline.monospacedDigit())
                .foregroundStyle(RiverheadTheme.textPrimary)
                .minimumScaleFactor(0.75)
                .lineLimit(1)
            Text(note)
                .font(.footnote)
                .foregroundStyle(.muted)
        }
        .frame(maxWidth: .infinity, minHeight: 72, alignment: .leading)
        .padding(10)
        .background(RiverheadTheme.accent.opacity(0.06), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }

    private func compactValue(_ label: String, _ value: Double) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.footnote)
                .foregroundStyle(.muted)
            Text(moneyShortProgram(value))
                .font(.footnote.monospacedDigit().weight(.bold))
                .foregroundStyle(RiverheadTheme.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func programKeyValue(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label)
                .foregroundStyle(.muted)
            Spacer(minLength: 12)
            Text(value)
                .monospacedDigit()
                .foregroundStyle(RiverheadTheme.textPrimary)
                .multilineTextAlignment(.trailing)
        }
        .font(.footnote)
    }

    private func recovery(_ document: ProgramBudgetParityDocument) -> Double {
        guard document.totals.fullCost > 0 else { return 0 }
        return document.totals.earned / document.totals.fullCost * 100
    }

    private func loadIfNeeded() async {
        guard !didLoad else { return }
        await load(force: false)
    }

    private func load(force: Bool) async {
        if isLoading { return }
        if didLoad && !force { return }

        isLoading = true
        do {
            document = try await ProgramBudgetParityClient.load()
            didLoad = true
            useWebFallback = false
            isShowingBundledCopy = false
        } catch {
            // Offline is the usual reason this fails, and the web page needs the
            // same network that just failed. bundled() ships the same contract,
            // so prefer it and fall through to the web page only when even the
            // bundled copy cannot be decoded.
            if let offline = ProgramBudgetParityClient.bundled() {
                document = offline
                isShowingBundledCopy = true
                useWebFallback = false
            } else {
                useWebFallback = true
            }
        }
        isLoading = false
    }
}

private struct ProgramBudgetDetailView: View {
    let program: ProgramBudgetParityDocument.Program
    let payrollYear: Int

    var body: some View {
        List {
            Section {
                Text(program.plain)
                    .font(.headline)
                Text(program.narrative)
                    .font(.subheadline)
                    .foregroundStyle(.muted)
            }

            Section("Cost & recovery") {
                programDetailKV("Direct appropriations", moneyProgram(program.direct))
                programDetailKV("Allocated benefits", moneyProgram(program.benefits))
                programDetailKV("Full cost", moneyProgram(program.fullCost))
                programDetailKV("Earned back", moneyProgram(program.earned))
                programDetailKV("Not covered by fees", moneyProgram(program.net))
                programDetailKV("Cost recovery", String(format: "%.1f%%", program.recoveryPct))
                programDetailKV("Net / resident", moneyProgram(program.netPerResident))
                programDetailKV("Net / household", moneyProgram(program.netPerHousehold))
                programDetailKV("Staff", program.staff > 0 ? "\(program.staff) (\(payrollYear) headcount)" : "Contracted / no mapped payroll")
            }

            Section("What it buys") {
                ForEach(Array(program.buys.enumerated()), id: \.offset) { _, item in
                    Label(item, systemImage: "checkmark.circle")
                }
            }

            Section("Biggest departments") {
                ForEach(program.departments.prefix(12)) { department in
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(department.name)
                                .font(.subheadline.weight(.semibold))
                            Text("\(department.fund) • function \(department.code)")
                                .font(.footnote)
                                .foregroundStyle(.muted)
                        }
                        Spacer(minLength: 10)
                        Text(moneyShortProgram(department.amount))
                            .font(.footnote.monospacedDigit().weight(.semibold))
                    }
                }
            }

            if !program.topRevenues.isEmpty {
                Section("Top service revenues") {
                    ForEach(Array(program.topRevenues.enumerated()), id: \.offset) { _, revenue in
                        HStack(alignment: .top) {
                            Text(revenue.name)
                            Spacer(minLength: 10)
                            Text(moneyShortProgram(revenue.amount))
                                .monospacedDigit()
                        }
                        .font(.subheadline)
                    }
                }
            }
        }
        .navigationTitle(program.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func programDetailKV(_ label: String, _ value: String) -> some View {
        LabeledContent(label) {
            Text(value)
                .monospacedDigit()
                .multilineTextAlignment(.trailing)
        }
    }
}

private extension View {
    func programParityCard() -> some View {
        // Delegates to the shared card so every screen in the app matches.
        riverheadCard()
    }
}

private func shortProgramName(_ name: String) -> String {
    switch name {
    case "General Government Support": return "General Gov."
    case "Economic Assistance & Opportunity": return "Economic / Aid"
    case "Home & Community Services": return "Home / Community"
    case "Culture & Recreation": return "Culture / Rec."
    default: return name
    }
}

private func moneyProgram(_ value: Double) -> String {
    value.formatted(.currency(code: "USD").precision(.fractionLength(0)))
}

private func moneyShortProgram(_ value: Double) -> String {
    let sign = value < 0 ? "-" : ""
    let amount = abs(value)
    if amount >= 1_000_000_000 {
        return "\(sign)$\(String(format: "%.1f", amount / 1_000_000_000))B"
    }
    if amount >= 1_000_000 {
        return "\(sign)$\(String(format: amount < 10_000_000 ? "%.2f" : "%.1f", amount / 1_000_000))M"
    }
    if amount >= 10_000 {
        return "\(sign)$\(String(format: "%.0f", amount / 1_000))K"
    }
    return moneyProgram(value)
}
