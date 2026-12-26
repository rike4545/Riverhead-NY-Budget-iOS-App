//
//  SavedScenariosView.swift
//  Riverhead NY Budget App
//
//  What a change in the Town's levy would mean for one home, worked out from the adopted rate, with a few saved to
//  compare. The saved ones stay on the device.
//

import SwiftUI

/// One saved "what if". `assessment` keeps its first name in the saved file: it is the home's market value.
struct SavedBudgetScenario: Identifiable, Codable, Hashable {
    var id = UUID()
    var name: String
    var assessment: Double
    var levyChangePercent: Double
    var note: String
    var createdAt = Date()

    /// The home's Town tax at a rate per $1,000 of assessed value.
    static func townTax(market: Double, rate: Double) -> Double {
        market * TownTaxRates.homeRatio / 100 / 1_000 * rate
    }

    /// What the change adds to the home's Town tax in a year: with the same homes sharing the levy, a levy 2% higher makes
    /// each Town tax 2% higher.
    func yearlyChange(rate: Double) -> Double {
        Self.townTax(market: assessment, rate: rate) * levyChangePercent / 100
    }
}

struct SavedScenariosView: View {
    @AppStorage("Riverhead.savedBudgetScenarios") private var savedRaw = ""
    @State private var name = ""
    @State private var market = TypicalTownTax.bundled?.market ?? 600_000
    @State private var change = 2.0
    @State private var note = ""

    private let now = TownTaxRates.bundled?.years.last

    private var saved: [SavedBudgetScenario] {
        (try? JSONDecoder().decode([SavedBudgetScenario].self, from: Data(savedRaw.utf8))) ?? []
    }

    var body: some View {
        PageScroll(
            "Saved tax scenarios",
            topic: .taxes,
            intro: "What a change in the Town’s levy would mean for one home, from the rate the Board adopted. Save a few and compare them before a meeting."
        ) {
            if let now {
                form(now)
                savedCard(now)
                SourceNote("The home’s assessed value is taken as \(percent(TownTaxRates.homeRatio, digits: 2)) of its market value, the State’s residential ratio for Riverhead on the 2025–26 rate sheet. The tax is at the \(String(now.year)) Town-wide rate, \(now.total.formatted(.number.precision(.fractionLength(3)))) per $1,000. It covers Town taxes only, and assumes the same homes share the levy. An estimate, not a bill.")
            }
            PageLinks("Go further", paths: ["/tax-bill/", "/scenarios/", "/three-year-outlook/", "/tax-cap/"])
        }
    }

    private func form(_ now: TownTaxRates.Year) -> some View {
        let tax = SavedBudgetScenario.townTax(market: market, rate: now.total)
        return PageCard(title: "Try one") {
            DollarField(label: "The home’s market value", value: $market, hint: "What it would sell for. The median one-family home on the 2026 roll is \(dollars(TypicalTownTax.bundled?.market ?? 0)).")
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text("Change in the levy").font(.subheadline.bold()).foregroundStyle(RiverheadTheme.title)
                    Spacer()
                    Text(signedPercent(change)).font(.subheadline.bold()).monospacedDigit()
                }
                .accessibilityHidden(true)
                Slider(value: $change, in: -5...10, step: 0.25)
                    .accessibilityLabel("Change in the levy")
                    .accessibilityValue(signedPercent(change))
            }
            InfoBox {
                Text(markdown("This home’s Town tax is about **\(dollars(tax))** in \(String(now.year)). A levy \(change >= 0 ? "up" : "down") \(percent(abs(change), digits: 2)) would make it about **\(dollars(abs(tax * change / 100))) a year \(change >= 0 ? "more" : "less")**."))
            }
            box("A name for it", text: $name, example: "The tax cap")
            box("A note (optional)", text: $note, example: "Why it matters")
            Button(action: save) {
                Label("Save it", systemImage: "tray.and.arrow.down.fill").frame(maxWidth: .infinity, minHeight: 30)
            }
            .buttonStyle(.borderedProminent)
            .tint(RiverheadTheme.buttonFill)
        }
    }

    private func box(_ label: String, text: Binding<String>, example: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label).font(.subheadline.bold()).foregroundStyle(RiverheadTheme.title).accessibilityHidden(true)
            TextField(example, text: text)
                .padding(.horizontal, 12)
                .frame(minHeight: 44)
                .background(RiverheadTheme.Surface.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(RiverheadTheme.textSecondary, lineWidth: 1))
                .accessibilityLabel(label)
        }
    }

    private func savedCard(_ now: TownTaxRates.Year) -> some View {
        PageCard(title: "Saved") {
            if saved.isEmpty {
                Text("Nothing saved yet. Each one you save is listed here with its yearly cost.")
                    .font(.subheadline)
                    .foregroundStyle(RiverheadTheme.textBody)
            } else {
                let most = max(saved.map { abs($0.yearlyChange(rate: now.total)) }.max() ?? 1, 1)
                ForEach(saved) { item in
                    let yearly = item.yearlyChange(rate: now.total)
                    if item.id != saved.first?.id { Divider() }
                    BarRow(
                        label: item.name,
                        value: signedDollars(yearly) + " a year",
                        share: abs(yearly) / most,
                        color: yearly >= 0 ? RiverheadTheme.Series.gold : RiverheadTheme.Series.teal,
                        note: "\(dollars(item.assessment)) home, levy \(signedPercent(item.levyChangePercent))" + (item.note.isEmpty ? "" : ". \(item.note)")
                    )
                    HStack(spacing: 18) {
                        Button("Use these numbers") { load(item) }
                        ShareLink("Share", item: shared(item, yearly))
                            .labelStyle(.titleOnly)
                        Button("Delete", role: .destructive) { store(saved.filter { $0.id != item.id }) }
                            .foregroundStyle(.inkRed)
                    }
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(RiverheadTheme.link)
                    .frame(minHeight: 32)
                }
            }
        }
    }

    private func signedPercent(_ value: Double) -> String {
        (value > 0 ? "+" : value < 0 ? "−" : "") + percent(abs(value), digits: 2)
    }

    private func shared(_ item: SavedBudgetScenario, _ yearly: Double) -> String {
        """
        \(item.name)
        Home’s market value: \(dollars(item.assessment))
        Change in the Town levy: \(signedPercent(item.levyChangePercent))
        Change in the home’s Town tax: about \(signedDollars(yearly)) a year\(item.note.isEmpty ? "" : "\n\(item.note)")
        An estimate from the unofficial Riverhead NY Budget app, not a bill.
        """
    }

    private func save() {
        let title = name.trimmingCharacters(in: .whitespacesAndNewlines)
        store(saved + [SavedBudgetScenario(name: title.isEmpty ? "Levy \(signedPercent(change))" : title, assessment: market, levyChangePercent: change, note: note)])
        name = ""
        note = ""
    }

    private func load(_ item: SavedBudgetScenario) {
        market = item.assessment
        change = item.levyChangePercent
    }

    private func store(_ items: [SavedBudgetScenario]) {
        savedRaw = (try? JSONEncoder().encode(items)).flatMap { String(data: $0, encoding: .utf8) } ?? savedRaw
    }
}

#Preview {
    NavigationStack { SavedScenariosView() }
}
