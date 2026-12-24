import SwiftUI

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

    /// The newest adopted budget's rates per $1,000, from the bundled budget-stages.json
    /// (the "Total Town Wide" row and each town-wide fund's rate). Nil until a year newer
    /// than this document's 2026 rates is adopted, or when the bundle lacks the file.
    static var newerAdoptedRates: (year: Int, rates: Rates)? {
        guard let year = BudgetStages.currentYear, year > 2026,
              let tw = BudgetStages.current?.townWide,
              let gf = tw.fundRates?["A01"]?.rate,
              let hw = tw.fundRates?["DA1"]?.rate,
              let sl = tw.fundRates?["SL1"]?.rate else { return nil }
        return (year, Rates(generalFund: gf, highway: hw, streetLighting: sl, totalTownWide: tw.rate))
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

private enum TaxBillInputMode: String, CaseIterable, Identifiable {
    case assessed = "Assessed value"
    case market = "Market value"

    var id: String { rawValue }
}

private struct TaxBillEstimate {
    let generalFund: Double
    let highway: Double
    let streetLighting: Double
    let total: Double
}

@MainActor
struct NativeTaxBillParityView: View {
    @State private var document: TaxBillParityDocument?
    @State private var loadFailed = false
    @State private var inputMode: TaxBillInputMode = .assessed
    @State private var assessedValue = 45_000.0
    @State private var marketValue = 550_000.0
    @State private var townExemption = 0.0

    private static let contractURL = URL(string: "https://rike4545.github.io/Riverhead-NY-Budget-Web-App/data/tax-bill.json")!
    private static let webFallbackURL = URL(string: "https://rike4545.github.io/Riverhead-NY-Budget-Web-App/tax-bill/")!

    var body: some View {
        Group {
            if let document {
                content(document)
            } else if loadFailed {
                WebContentView(url: Self.webFallbackURL, title: "My Taxes")
            } else {
                ProgressView("Loading canonical tax-rate data…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .navigationTitle("My Taxes")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await loadContract()
        }
    }

    @ViewBuilder
    private func content(_ data: TaxBillParityDocument) -> some View {
        let effectiveAssessed = inputMode == .assessed
            ? assessedValue
            : marketValue * (data.equalization.residentialAssessmentRatio / 100)
        // The newest adopted year against the one before: 2027 against 2026 once the
        // 2027 budget is adopted, else this document's 2026 against 2025.
        let newer = TaxBillParityDocument.newerAdoptedRates
        let newYear = newer?.year ?? 2026
        let oldYear = newer == nil ? 2025 : 2026
        let newRates = newer?.rates ?? data.rates2026
        let oldRates = newer == nil ? data.rates2025 : data.rates2026
        let estimateNew = estimate(
            assessedValue: effectiveAssessed,
            reduction: townExemption,
            rates: newRates
        )
        let estimateOld = estimate(
            assessedValue: effectiveAssessed,
            reduction: townExemption,
            rates: oldRates
        )
        let difference = estimateNew.total - estimateOld.total
        let rateChange = newRates.totalTownWide - oldRates.totalTownWide
        let rateChangePercent = oldRates.totalTownWide == 0
            ? 0
            : rateChange / oldRates.totalTownWide * 100

        ScrollView {
            LazyVStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Canonical web calculation", systemImage: "checkmark.seal.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(RiverheadTheme.brandTeal)
                    Text(data.title)
                        .font(.title2.weight(.bold))
                        .foregroundStyle(RiverheadTheme.textPrimary)
                    Text(data.intro)
                        .font(.subheadline)
                        .foregroundStyle(.muted)
                }
                .parityCard()

                VStack(alignment: .leading, spacing: 8) {
                    Text("What changed")
                        .font(.caption.weight(.bold))
                        .textCase(.uppercase)
                        .foregroundStyle(RiverheadTheme.accent)
                    Text("The Town-wide rate \(rateChange >= 0 ? "rose" : "fell") from \(oldRates.totalTownWide, specifier: "%.3f") in \(String(oldYear)) to \(newRates.totalTownWide, specifier: "%.3f") per $1,000 in the \(String(newYear)) adopted budget.")
                        .font(.headline)
                    Text("That is \(rateChange >= 0 ? "an increase" : "a decrease") of \(abs(rateChange), specifier: "%.3f") per $1,000, or about \(abs(rateChangePercent), specifier: "%.1f")%. The calculator translates that change into dollars for your property.")
                        .font(.footnote)
                        .foregroundStyle(.muted)
                }
                .parityCard()

                VStack(alignment: .leading, spacing: 12) {
                    Picker("Input", selection: $inputMode) {
                        ForEach(TaxBillInputMode.allCases) { mode in
                            Text(mode.rawValue).tag(mode)
                        }
                    }
                    .pickerStyle(.segmented)

                    if inputMode == .assessed {
                        sliderField(
                            title: "Assessed value",
                            value: $assessedValue,
                            range: 5_000...300_000,
                            step: 1_000,
                            displayValue: currency(assessedValue),
                            hint: "Use the assessed value from your tax bill or assessment notice."
                        )
                    } else {
                        sliderField(
                            title: "Market value",
                            value: $marketValue,
                            range: 200_000...1_500_000,
                            step: 10_000,
                            displayValue: currency(marketValue),
                            // `hint` is a String, not a LocalizedStringKey, so the
                            // `specifier:` interpolation SwiftUI provides for Text
                            // does not exist here. Format it before interpolating.
                            hint: "Estimated assessed value: \(currency(effectiveAssessed)) using Riverhead's \(String(format: "%.2f", data.equalization.residentialAssessmentRatio))% residential assessment ratio. This conversion is an approximation."
                        )
                    }

                    sliderField(
                        title: "Exemptions that lower Town taxes (if any)",
                        value: $townExemption,
                        range: 0...30_000,
                        step: 500,
                        displayValue: currency(townExemption),
                        hint: "The assessed value your bill exempts from the Town tax: veterans’, senior citizens’ or disability exemptions. Leave STAR out: it lowers school taxes only and does not change the Town portion."
                    )
                }
                .parityCard()

                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("\(String(newYear)) Town portion (estimated)")
                            .font(.headline)
                            .accessibilityAddTraits(.isHeader)
                        Spacer()
                        Text(currency(estimateNew.total))
                            .font(.title2.weight(.bold))
                            .monospacedDigit()
                    }

                    HStack {
                        Text("\(String(oldYear)) (for comparison)")
                        Spacer()
                        Text(currency(estimateOld.total))
                    }
                    .font(.subheadline)
                    .foregroundStyle(.muted)

                    HStack {
                        Text("Change vs. \(String(oldYear))")
                            .fontWeight(.semibold)
                        Spacer()
                        Text("\(difference >= 0 ? "+" : "")\(currency(difference))")
                            .fontWeight(.bold)
                            .foregroundStyle(difference >= 0 ? RiverheadTheme.brandCoral : RiverheadTheme.brandTeal)
                    }

                    Divider()

                    componentRow("General Fund", estimateNew.generalFund)
                    componentRow("Highway Fund", estimateNew.highway)
                    componentRow("Street Lighting", estimateNew.streetLighting)

                    Text("This estimates only the Town portion. County, school, fire, and library taxes are separate line items on the actual bill.")
                        .font(.caption)
                        .foregroundStyle(.muted)
                }
                .parityCard()

                if let levyFunds = data.levyFunds, !levyFunds.isEmpty, let levyTotal = data.levyTotal {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("How the 2026 Town-wide property-tax levy is allocated")
                            .font(.headline)
                            .accessibilityAddTraits(.isHeader)
                        Text("This is a levy-by-fund view, not a claim that the Town spends the same percentage on a particular service. Funds can also receive fees, grants, other revenues, or fund balance.")
                            .font(.caption)
                            .foregroundStyle(.muted)

                        ForEach(levyFunds) { fund in
                            let share = levyTotal > 0 ? fund.taxLevy2026 / levyTotal : 0
                            VStack(alignment: .leading, spacing: 5) {
                                HStack(alignment: .firstTextBaseline) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(fund.name)
                                            .font(.subheadline.weight(.semibold))
                                        Text("\(fund.code) · \(fund.description)")
                                            .font(.caption2)
                                            .foregroundStyle(.muted)
                                    }
                                    Spacer(minLength: 10)
                                    Text(currency(fund.taxLevy2026))
                                        .font(.caption.weight(.bold))
                                        .monospacedDigit()
                                }
                                ProgressView(value: share)
                                Text("\(share * 100, specifier: "%.1f")% of levy")
                                    .font(.caption2)
                                    .foregroundStyle(.muted)
                            }
                            .padding(.vertical, 4)
                        }

                        Divider()
                        HStack {
                            Text("Total tax levy represented above")
                                .font(.caption)
                                .foregroundStyle(.muted)
                            Spacer()
                            Text(currency(levyTotal))
                                .font(.subheadline.weight(.bold))
                        }
                    }
                    .parityCard()
                }

                VStack(alignment: .leading, spacing: 8) {
                    Label("Use assessed value when you can", systemImage: "house.fill")
                        .font(.headline)
                    Text("Riverhead's residential assessment ratio was \(data.equalization.residentialAssessmentRatio, specifier: "%.2f")% for the referenced roll. Market-value conversion is only an approximation; the assessed value printed on a current bill or assessment notice is the better input.")
                        .font(.caption)
                        .foregroundStyle(.muted)
                    Text(data.equalization.note)
                        .font(.caption2)
                        .foregroundStyle(.muted)
                    if let url = URL(string: data.rateSource.url) {
                        Link("\(data.rateSource.title) ↗", destination: url)
                            .font(.caption.weight(.bold))
                    }
                    Text(data.rateSource.note)
                        .font(.caption2)
                        .foregroundStyle(.muted)
                }
                .parityCard()
            }
            .padding()
        }
        .background(RiverheadTheme.backgroundGradient.ignoresSafeArea())
    }

    private func estimate(
        assessedValue: Double,
        reduction: Double,
        rates: TaxBillParityDocument.Rates
    ) -> TaxBillEstimate {
        let taxableThousands = max(assessedValue - reduction, 0) / 1_000
        return TaxBillEstimate(
            generalFund: taxableThousands * rates.generalFund,
            highway: taxableThousands * rates.highway,
            streetLighting: taxableThousands * rates.streetLighting,
            total: taxableThousands * rates.totalTownWide
        )
    }

    @ViewBuilder
    private func sliderField(
        title: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        step: Double,
        displayValue: String,
        hint: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text(displayValue)
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(RiverheadTheme.accent)
                    .monospacedDigit()
            }
            Slider(value: value, in: range, step: step)
                .accessibilityLabel(title)
                .accessibilityValue(displayValue)
            Text(hint)
                .font(.caption2)
                .foregroundStyle(.muted)
        }
    }

    @ViewBuilder
    private func componentRow(_ label: String, _ value: Double) -> some View {
        HStack {
            Text(label)
                .font(.caption)
                .foregroundStyle(.muted)
            Spacer()
            Text(currency(value))
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
        }
    }

    private func currency(_ value: Double) -> String {
        value.formatted(.currency(code: "USD").precision(.fractionLength(0)))
    }

    private func loadContract() async {
        do {
            let (data, response) = try await URLSession.shared.data(from: Self.contractURL)
            guard let http = response as? HTTPURLResponse,
                  (200..<300).contains(http.statusCode) else {
                loadFailed = true
                return
            }
            document = try JSONDecoder().decode(TaxBillParityDocument.self, from: data)
        } catch {
            loadFailed = true
        }
    }
}

private extension View {
    func parityCard() -> some View {
        // Delegates to the shared card so every screen in the app matches.
        riverheadCard()
    }
}
