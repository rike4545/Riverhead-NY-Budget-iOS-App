//
//  MyTaxesView.swift
//  Riverhead NY Budget App
//
//  Resident-facing calculator:
//   • Estimate Town property tax from assessed value, exemptions, and rate
//   • Where the tax goes, by fund, and what the General Fund pays for (TownTaxReceipt)
//   • Educational tax cap + TBGF explainer with links to NYS guidance
//   • Context card: your bill as a tiny slice of the Town-wide levy
//
//  The calculators start from published figures: the median home on the assessment
//  roll, the adopted rates and levy, and the State's tax-cap factors.
//

import SwiftUI

@MainActor
struct MyTaxesView: View {
    // Persisted inputs
    @AppStorage(SavedAssessedValue.key) private var assessedValue: Double = AssessmentRollSummary.typicalAssessed
    @AppStorage("tax_exemptions")       private var exemptions: Double = 0
    @AppStorage("tax_rate_per_1000")    private var ratePerThousand: Double = BudgetStages.current?.townWide?.rate ?? 72.487
    @AppStorage("cap_prior_year_levy")  private var priorYearLevy: Double = RiverheadTaxCap2027.priorYearLevy
    @AppStorage("cap_cpi_percent")      private var cpiPercent: Double = RiverheadTaxCap2027.allowableGrowthPercent
    @AppStorage("cap_tbgf")             private var tbgf: Double = RiverheadTaxCap2027.taxBaseGrowthFactor

    @FocusState private var fieldFocus: Field?
    private enum Field { case assessed, exemptions, rate, levy, cpi, tbgf }

    // Sheet state for “Learn more” links
    @State private var activeLearnMoreURL: URL?
    @State private var isShowingLearnMore: Bool = false

    private let cardBG: Material = .thinMaterial
    private let borderColor = Color(uiColor: .separator).opacity(0.25)
    private let contextLevyYear: Int = BudgetStages.currentYear ?? 2027
    // The presets use the newest adopted budget's own rate table (budget-stages.json,
    // "Total Town Wide" and each town-wide fund). 2027: 62.710 + 8.893 + 0.884 = 72.487.
    private let receiverGeneralTownRate: Double = BudgetStages.current?.townWide?.fundRates?["A01"]?.rate ?? 62.71
    private let receiverHighwayRate: Double = BudgetStages.current?.townWide?.fundRates?["DA1"]?.rate ?? 8.893
    private let receiverStreetLightingRate: Double = BudgetStages.current?.townWide?.fundRates?["SL1"]?.rate ?? 0.884
    /// Rates a saved setting may hold from an earlier preset: the 2025-2026 Receiver of Taxes
    /// sheet (General Town 61.9482, + Highway 70.643) and the 2026 Adopted "Total Town Wide" 71.598.
    private static let olderPresets: [(rate: Double, kind: RBPropertyTaxRateSource)] = [
        (61.9482, .generalTown), (61.9482 + 8.6948, .generalTownAndHighway), (71.598, .totalTownWide),
    ]
    @AppStorage("tax_rate_year") private var rateYear: Int = 0
    private let riverheadSewerRentRate: Double = 11.4606
    private let calvertonSewerRentRate: Double = 79.2149

    // MARK: - Core tax math

    private var taxEstimate: RBPropertyTaxEstimate {
        RBPropertyTaxEstimate(
            assessedValue: assessedValue,
            exemptions: exemptions,
            ratePerThousand: ratePerThousand
        )
    }

    private var sanitizedExemptions: Double { taxEstimate.sanitizedExemptions }
    private var sanitizedRate: Double { taxEstimate.sanitizedRate }
    private var taxable: Double { taxEstimate.taxableAssessedValue }
    private var annualTax: Double { taxEstimate.annualTax }
    private var monthlyTax: Double { taxEstimate.monthlyTax }
    private var receiverGeneralAndHighwayRate: Double { receiverGeneralTownRate + receiverHighwayRate }
    private var receiverTotalTownWideRate: Double { receiverGeneralTownRate + receiverHighwayRate + receiverStreetLightingRate }

    private var taxCapEstimate: RBPropertyTaxCapEstimate {
        RBPropertyTaxCapEstimate(
            priorYearLevy: priorYearLevy,
            cpiPercent: cpiPercent,
            taxBaseGrowthFactor: tbgf
        )
    }

    private var rateSourceLabel: String { rateSource.label }

    private var rateSource: RBPropertyTaxRateSource {
        RBPropertyTaxRateSource.classify(
            rate: ratePerThousand,
            generalTownRate: receiverGeneralTownRate,
            highwayRate: receiverHighwayRate,
            streetLightingRate: receiverStreetLightingRate
        )
    }

    // MARK: - Where the tax goes

    /// The estimate's town-wide funds, each at its adopted rate. Empty for a typed-in rate.
    private var fundParts: [TownTaxReceipt.FundPart] {
        TownTaxReceipt.fundParts(
            for: rateSource,
            general: receiverGeneralTownRate,
            highway: receiverHighwayRate,
            streetLighting: receiverStreetLightingRate
        )
    }

    // MARK: - Tax cap math (simplified demo)

    private var allowableGrowthPercent: Double { taxCapEstimate.allowableGrowthPercent }
    private var illustrativeLevyLimit: Double { taxCapEstimate.illustrativeLevyLimit }
    private var levyChangeAmount: Double { taxCapEstimate.levyChangeAmount }

    // MARK: - Your part of the levy

    /// The levy the chosen rate raises across the Town, from the newest adopted budget. A
    /// rate the reader typed in is set beside the whole town-wide levy.
    private var levyContext: (name: String, levy: Double)? {
        guard let budget = BudgetStages.current else { return nil }
        let general = budget.funds["A01"]?.levy ?? 0
        let highway = budget.funds["DA1"]?.levy ?? 0
        let context: (name: String, levy: Double)
        switch rateSource {
        case .generalTown: context = ("General Fund levy", general)
        case .generalTownAndHighway: context = ("General and Highway levy", general + highway)
        case .totalTownWide, .custom: context = ("town-wide levy", budget.townWide?.levy ?? 0)
        }
        return context.levy > 0 ? context : nil
    }

    // MARK: - Body

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    header
                    inputsCard
                    resultsCard
                    budgetContextCard
                    receiverReferenceCard
                    receiptCard
                    taxCapCard
                    disclaimerCard
                }
                .padding(.horizontal)
                .padding(.bottom, 24)
            }
            .navigationTitle("My Taxes")
            .scrollDismissesKeyboard(.interactively)
            .onAppear(perform: moveOlderPresetForward)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("Done") { fieldFocus = nil }
                }
            }
            .sheet(isPresented: $isShowingLearnMore) {
                if let url = activeLearnMoreURL {
                    SafariView(url: url)
                        .ignoresSafeArea()
                } else {
                    Text("No URL to display.")
                        .padding()
                }
            }
        }
    }

    /// A rate saved from an earlier year's preset moves to the same preset in the newest
    /// adopted budget, once. A rate the reader typed in is left alone.
    private func moveOlderPresetForward() {
        guard rateYear < contextLevyYear else { return }
        if let match = Self.olderPresets.first(where: { ratePerThousand.isApproximately($0.rate) }) {
            switch match.kind {
            case .generalTown: ratePerThousand = receiverGeneralTownRate
            case .generalTownAndHighway: ratePerThousand = receiverGeneralAndHighwayRate
            case .totalTownWide: ratePerThousand = receiverTotalTownWideRate
            case .custom: break
            }
        }
        rateYear = contextLevyYear
    }

    // MARK: - Sections

    private var header: some View {
        VStack(spacing: 8) {
            Text("Estimate your Town tax and see how it relates to the overall budget.")
                .font(.subheadline)
                .foregroundStyle(.muted)
                .multilineTextAlignment(.center)
        }
        .padding(.top, 6)
    }

    private var inputsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Inputs", systemImage: "slider.horizontal.3")
                    .font(.headline)
                Spacer()
                    Button {
                        withMotionAnimation {
                            assessedValue = AssessmentRollSummary.typicalAssessed
                            exemptions = 0
                            ratePerThousand = receiverTotalTownWideRate
                        }
                    } label: {
                        Label("Reset", systemImage: "arrow.counterclockwise")
                            .font(.caption)
                }
            }

            CurrencyField(title: "Assessed Value", value: $assessedValue)
                .focused($fieldFocus, equals: .assessed)

            CurrencyField(title: "Exemptions (optional)", value: $exemptions)
                .focused($fieldFocus, equals: .exemptions)

            VStack(alignment: .leading, spacing: 4) {
                Text("Tax Rate per $1,000")
                    .font(.subheadline.weight(.semibold))
                HStack(spacing: 8) {
                    TextField(
                        "Rate",
                        value: $ratePerThousand,
                        // The budget prints rates to three places. Rounding one here would
                        // turn it into a typed-in rate as soon as the field is touched.
                        format: .number.precision(.fractionLength(3))
                    )
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.roundedBorder)
                    .focused($fieldFocus, equals: .rate)

                    Text("per $1,000")
                        .font(.caption)
                        .foregroundStyle(.muted)
                }

                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) {
                        ratePresetButton("General Town", rate: receiverGeneralTownRate)
                        ratePresetButton("General + Highway", rate: receiverGeneralAndHighwayRate)
                        ratePresetButton("Total Town Wide", rate: receiverTotalTownWideRate)
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        ratePresetButton("General Town", rate: receiverGeneralTownRate)
                        ratePresetButton("General + Highway", rate: receiverGeneralAndHighwayRate)
                        ratePresetButton("Total Town Wide", rate: receiverTotalTownWideRate)
                    }
                }

                Label(rateSourceLabel, systemImage: "checkmark.seal")
                    .font(.caption)
                    .foregroundStyle(.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Text("Use the assessed value printed on your tax bill, not what the home would sell for. In Riverhead it is a small number, usually $20,000 to $100,000. This starts at \(homeDollars(AssessmentRollSummary.typicalAssessed)), the median one-family home on the \(String(AssessmentRollSummary.rollYear)) final roll.")
                .font(.caption)
                .foregroundStyle(.muted)
        }
        .padding()
        .background(cardBG, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(borderColor))
    }

    private var resultsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Estimate", systemImage: "banknote")
                .font(.headline)

            sourceChipStrip([
                ("User inputs", "person.crop.square", Color.accentColor),
                ("App estimate", "function", .inkOrange),
                ("Not a bill", "exclamationmark.triangle", .inkRed)
            ])

            VStack(spacing: 8) {
                statRow(label: "Taxable Assessed Value", value: taxable, style: .currency)
                Divider().opacity(0.2)
                statRow(label: "Estimated Annual Town Tax", value: annualTax, style: .currencyBig)
                statRow(label: "Estimated Monthly", value: monthlyTax, style: .currency)
            }
            .accessibilityElement(children: .combine)

            Text("Using \(rateSourceLabel.lowercased()) at \(ratePerThousand.formatted(.number.precision(.fractionLength(4)))) per $1,000.")
                .font(.caption2)
                .foregroundStyle(.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding()
        .background(cardBG, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(borderColor))
    }

    /// The estimate beside the levy its rate raises across the Town.
    @ViewBuilder
    private var budgetContextCard: some View {
        if let context = levyContext {
            let share = min(max(annualTax / context.levy, 0), 1)

            VStack(alignment: .leading, spacing: 10) {
                Label("How this fits into the budget", systemImage: "chart.pie")
                    .font(.headline)

                Text("Your estimate beside the whole \(String(contextLevyYear)) \(context.name), from the adopted budget.")
                    .font(.caption)
                    .foregroundStyle(.muted)

                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(String(contextLevyYear)) \(context.name)")
                            .font(.subheadline)
                            .foregroundStyle(.muted)
                        Text(homeDollars(context.levy))
                            .font(.title3.weight(.semibold))
                            .monospacedDigit()
                    }

                    Spacer()

                    VStack(alignment: .trailing, spacing: 4) {
                        Text("Your estimated share")
                            .font(.subheadline)
                            .foregroundStyle(.muted)
                        Text("\(share * 100, specifier: "%.4f")%")
                            .font(.title3.weight(.bold))
                            .monospacedDigit()
                    }
                }
                .accessibilityElement(children: .combine)

                Text("An estimate from your inputs. Water, sewer, ambulance and other district charges are separate lines on your bill.")
                    .font(.caption2)
                    .foregroundStyle(.muted)
            }
            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(cardBG, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(borderColor))
        }
    }

    private var receiverReferenceCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Receiver of Taxes reference", systemImage: "list.bullet.rectangle")
                .font(.headline)

            Text("The rate presets above use the \(String(contextLevyYear)) Adopted Budget's rate table. For last year's bill, Riverhead's official 2025-2026 Receiver of Taxes sheet shows how district charges stack on top of the Town-wide bill. It lists General Town at `61.9482` per $1,000 of assessed value, Highway at `8.6948`, Riverhead Sewer Rent at `11.4606`, Calverton Sewer Rent at `79.2149`, and a single-family residential refuse-collection charge of `$482.40`. The same sheet reports a 2025 equalization rate of `8.16%` and a residential assessment ratio of `7.44%`. The Town's Receiver of Taxes archive also preserves annual tax-rate PDFs back through `2013-2014`, which makes historical year-over-year comparison possible. Town Code also makes clear that Calverton sewer rents are set annually by Town Board resolution with the sewer budget, collected by the Receiver of Taxes, and become a lien on the served property.")
                .font(.caption)
                .foregroundStyle(.muted)

            sourceChipStrip([
                ("Official rate sheet", "building.columns", Color.accentColor),
                ("2025-2026", "calendar", .muted)
            ])

            VStack(spacing: 8) {
                statTextRow(label: "2025-2026 General Town rate", valueText: "61.9482 / $1,000")
                statTextRow(label: "2025-2026 Highway rate", valueText: "8.6948 / $1,000")
                statTextRow(label: "Riverhead Sewer Rent", valueText: "11.4606 / $1,000")
                statTextRow(label: "Calverton Sewer Rent", valueText: "79.2149 / $1,000")
                statTextRow(label: "Single-family refuse collection", valueText: "$482.40")
                statTextRow(label: "Calverton sewer-rent timing", valueText: "Adopted in November")
            }
        }
        .padding()
        .background(cardBG, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(borderColor))
    }

    private var receiptCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Where your dollars go", systemImage: "chart.bar.doc.horizontal")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)

            if annualTax <= 0 {
                Text("Enter values above to see which funds your tax goes to.")
                    .font(.subheadline)
                    .foregroundStyle(.muted)
            } else if fundParts.isEmpty {
                Text("You typed in your own rate, so the adopted budget doesn’t say how it divides. Choose one of the rates above to see which funds it goes to.")
                    .font(.subheadline)
                    .foregroundStyle(.muted)
            } else {
                VStack(spacing: 10) {
                    ForEach(fundParts) { part in
                        ReceiptRow(
                            label: part.name,
                            share: part.share,
                            amount: (part.share * annualTax).formatted(.currency(code: "USD"))
                        )
                    }
                }
                .accessibilityElement(children: .contain)

                Text("Each fund’s share is its own rate in the \(String(contextLevyYear)) Adopted Budget.")
                    .font(.caption)
                    .foregroundStyle(.muted)
            }

            if let uses = TownTaxReceipt.generalFundUses, let general = BudgetStages.current?.generalFund {
                Divider().padding(.vertical, 4)

                Text("What the General Fund pays for")
                    .font(.subheadline.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)

                VStack(spacing: 10) {
                    ForEach(uses) { use in
                        ReceiptRow(
                            label: use.name,
                            share: use.share,
                            amount: homeDollars(use.amount)
                        )
                    }
                }
                .accessibilityElement(children: .contain)

                Text("Shares of the whole \(homeDollars(general.appropriations)) General Fund budget for \(String(contextLevyYear)). Your tax goes into that fund with State aid, fees and other money, so nobody can say which of these your own dollars paid for.")
                    .font(.caption)
                    .foregroundStyle(.muted)

                if let source = BudgetLines.sourceNote {
                    Text("Source: \(source)")
                        .font(.caption2)
                        .foregroundStyle(.muted)
                }
            }
        }
        .padding()
        .background(cardBG, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(borderColor))
    }

    private var taxCapCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Real Property Tax Cap & TBGF", systemImage: "percent")
                .font(.headline)

            Text("""
            New York’s property tax cap generally limits levy growth to the **lesser of 2% or inflation (CPI-U)**, with limited exclusions and a **60% override**. The **Tax Base Growth Factor (TBGF)** adjusts for physical growth in the tax base. This section is an **educational illustration** only; see official guidance for the full formula.
            """)
            .font(.caption)
            .foregroundStyle(.muted)

            VStack(spacing: 10) {
                CurrencyField(title: "Prior Year Total Tax Levy", value: $priorYearLevy)
                    .focused($fieldFocus, equals: .levy)

                HStack(spacing: 12) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("CPI (percent)")
                            .font(.subheadline.weight(.semibold))
                        TextField(
                            "CPI %",
                            value: $cpiPercent,
                            format: .number.precision(.fractionLength(2))
                        )
                        .keyboardType(.decimalPad)
                        .textFieldStyle(.roundedBorder)
                        .focused($fieldFocus, equals: .cpi)
                    }

                    VStack(alignment: .leading, spacing: 4) {
                        Text("Tax Base Growth Factor")
                            .font(.subheadline.weight(.semibold))
                        TextField(
                            "TBGF",
                            value: $tbgf,
                            format: .number.precision(.fractionLength(4))
                        )
                        .keyboardType(.decimalPad)
                        .textFieldStyle(.roundedBorder)
                        .focused($fieldFocus, equals: .tbgf)

                        Text("Riverhead’s for 2027: 1.0077")
                            .font(.caption2)
                            .foregroundStyle(.muted)
                    }
                }
            }

            Text("Starts from published figures: the 2026 adopted levy, \(homeDollars(RiverheadTaxCap2027.priorYearLevy)); the State Comptroller’s 2% growth limit for 2027; and Riverhead’s growth factor from the State Tax Department.")
                .font(.caption)
                .foregroundStyle(.muted)

            let currencyCode = Locale.current.currency?.identifier ?? "USD"

            VStack(spacing: 8) {
                HStack {
                    Text("Allowable growth (min of 2% or CPI)")
                        .font(.subheadline)
                    Spacer()
                    Text(String(format: "%.2f%%", allowableGrowthPercent * 100))
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                }

                HStack {
                    Text("Illustrative levy limit (simplified)")
                        .font(.subheadline)
                    Spacer()
                    Text(illustrativeLevyLimit,
                         format: .currency(code: currencyCode))
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                }

                HStack {
                    Text("Change vs. prior levy")
                        .font(.subheadline)
                    Spacer()
                    Text(levyChangeAmount,
                         format: .currency(code: currencyCode))
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Learn more")
                    .font(.subheadline.weight(.semibold))

                HStack {
                    Button {
                        if let url = URL(string: "https://www.tax.ny.gov/pdf/publications/orpts/capguidelines.pdf") {
                            activeLearnMoreURL = url
                            isShowingLearnMore = true
                        }
                    } label: {
                        Label("Publication 1000 (Guidelines)", systemImage: "book")
                    }

                    Spacer(minLength: 12)

                    Button {
                        if let url = URL(string: "https://www.osc.ny.gov/files/local-government/property-tax-cap/pdf/formula.pdf") {
                            activeLearnMoreURL = url
                            isShowingLearnMore = true
                        }
                    } label: {
                        Label("OSC Formula Worksheet (PDF)", systemImage: "doc.richtext")
                    }
                }
                .buttonStyle(.bordered)
            }


                HStack {
                    Button {
                        if let url = URL(string: "https://www.townofriverheadny.gov/189/Receiver-of-Taxes") {
                            activeLearnMoreURL = url
                            isShowingLearnMore = true
                        }
                    } label: {
                        Label("Receiver of Taxes", systemImage: "building.2")
                    }

                    Spacer(minLength: 12)

                    Button {
                        if let url = URL(string: "https://tax.egov.basgov.com/riverhead/Search/Search") {
                            activeLearnMoreURL = url
                            isShowingLearnMore = true
                        }
                    } label: {
                        Label("Online Tax Search", systemImage: "magnifyingglass")
                    }
                }
                .buttonStyle(.bordered)

                HStack {
                    Button {
                        if let url = URL(string: "https://www.townofriverheadny.gov/Archive.aspx?AMID=37") {
                            activeLearnMoreURL = url
                            isShowingLearnMore = true
                        }
                    } label: {
                        Label("Tax Rate Archive", systemImage: "clock.arrow.trianglehead.counterclockwise.rotate.90")
                    }

                    Spacer(minLength: 12)

                    Button {
                        if let url = URL(string: "https://ecode360.com/29710664") {
                            activeLearnMoreURL = url
                            isShowingLearnMore = true
                        }
                    } label: {
                        Label("Sewer Rent Law", systemImage: "scroll")
                    }

                    Spacer(minLength: 12)
                }
                .buttonStyle(.bordered)


            VStack(alignment: .leading, spacing: 6) {
                Text("Notes")
                    .font(.subheadline.weight(.semibold))

                Text("• Official levy-limit calculations include PILOT adjustments, carryover, capital exclusions, certain pension/tort exclusions, and the 60% override. This calculator leaves those out.")
                    .font(.caption)
                    .foregroundStyle(.muted)

                Text("• Always rely on the State Comptroller’s forms and guidance for official filings.")
                    .font(.caption)
                    .foregroundStyle(.muted)
            }
        }
        .padding()
        .background(cardBG, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(borderColor))
    }

    private var disclaimerCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Label("Disclaimer", systemImage: "exclamationmark.triangle")
                .font(.headline)

            Text("""
            This calculator is **not an official tax assessment**. It is provided for **informational purposes only** and should **not be relied upon for official tax situations**.

            For an accurate bill, please refer to the Town of Riverhead’s official assessment roll, adopted tax rates, and any applicable exemptions or special district charges.
            """)
            .font(.caption)
            .foregroundStyle(.muted)
        }
        .padding()
        .background(cardBG, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(borderColor))
    }

    // MARK: - Helpers

    private enum StatStyle { case currency, currencyBig }

    private func ratePresetButton(_ title: String, rate: Double) -> some View {
        Button {
            withMotionAnimation {
                ratePerThousand = rate
            }
        } label: {
            Label(title, systemImage: ratePerThousand.isApproximately(rate) ? "checkmark.circle.fill" : "circle")
                .font(.caption.weight(.semibold))
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .buttonStyle(.bordered)
        .tint(ratePerThousand.isApproximately(rate) ? Color.accentColor : Color.muted)
        .accessibilityLabel("Use \(title) tax rate")
        .accessibilityValue(rate.formatted(.number.precision(.fractionLength(4))) + " per one thousand dollars")
    }

    private func sourceChipStrip(_ items: [(label: String, icon: String, tint: Color)]) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) {
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    sourceChip(item.label, icon: item.icon, tint: item.tint)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    sourceChip(item.label, icon: item.icon, tint: item.tint)
                }
            }
        }
    }

    private func sourceChip(_ label: String, icon: String, tint: Color) -> some View {
        Label(label, systemImage: icon)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.primary)
            .lineLimit(1)
            .minimumScaleFactor(0.85)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(
                Capsule()
                    .fill(tint.opacity(0.13))
            )
            .overlay(
                Capsule()
                    .strokeBorder(tint.opacity(0.24), lineWidth: 1)
            )
            .accessibilityElement(children: .combine)
            .accessibilityLabel(label)
    }

    @ViewBuilder
    private func statRow(label: String, value: Double, style: StatStyle) -> some View {
        let currencyCode = Locale.current.currency?.identifier ?? "USD"

        HStack {
            Text(label)
                .font(.subheadline)
            Spacer()
            switch style {
            case .currency:
                Text(value, format: .currency(code: currencyCode))
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
            case .currencyBig:
                Text(value, format: .currency(code: currencyCode))
                    .font(.title3.weight(.bold))
                    .monospacedDigit()
            }
        }
        .accessibilityLabel(
            Text("\(label) \(value.formatted(.currency(code: currencyCode)))")
        )
    }

    private func statTextRow(label: String, valueText: String) -> some View {
        HStack {
            Text(label)
                .font(.subheadline)
            Spacer()
            Text(valueText)
                .font(.subheadline.weight(.semibold))
                .monospacedDigit()
        }
    }
}

// MARK: - Small subviews

private struct CurrencyField: View {
    let title: String
    @Binding var value: Double

    var body: some View {
        let currencyCode = Locale.current.currency?.identifier ?? "USD"

        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.subheadline.weight(.semibold))

            TextField(
                title,
                value: $value,
                format: .currency(code: currencyCode)
            )
            .keyboardType(.decimalPad)
            .textFieldStyle(.roundedBorder)
        }
    }
}

private struct ReceiptRow: View {
    let label: String
    /// From 0 to 1.
    let share: Double
    let amount: String

    private var percentText: String { String(format: "%.1f%%", share * 100) }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label)
                    .font(.subheadline)
                Spacer()
                Text(percentText)
                    .font(.caption)
                    .foregroundStyle(.muted)
                    .monospacedDigit()
            }

            GeometryReader { geo in
                let barWidth = max(
                    0,
                    min(geo.size.width, geo.size.width * CGFloat(share))
                )

                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.secondary.opacity(0.15))
                        .frame(height: 12)

                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.accentColor.opacity(0.6))
                        .frame(width: barWidth, height: 12)
                }
            }
            .frame(height: 12)

            HStack {
                Text(amount)
                    .font(.footnote.weight(.semibold))
                    .monospacedDigit()
                Spacer()
            }
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .combine)
        .accessibilityLabel(
            Text("\(label), \(percentText), \(amount)")
        )
    }
}

#Preview {
    MyTaxesView()
        .environment(RBBudgetStore())
}
