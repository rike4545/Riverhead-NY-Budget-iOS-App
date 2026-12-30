//
//  SettingsView.swift
//  Riverhead NY Budget App
//
//  App-wide settings: display preferences, property values, data management,
//  and the political-independence disclaimer.
//
//  Swift 6 · iOS 17+
//

import SwiftUI

@MainActor
struct SettingsView: View {

    // MARK: - Display
    @AppStorage("Riverhead.budgetMode")    private var budgetModeRaw: String   = BudgetAudienceMode.resident.rawValue
    @AppStorage("Riverhead.colorScheme")   private var colorSchemeRaw: String  = "system"

    // MARK: - My Property (shared with MyTaxesView)
    @AppStorage(SavedAssessedValue.key) private var assessedValue: Double = AssessmentRollSummary.typicalAssessed
    @AppStorage("tax_exemptions")      private var exemptions: Double      = 0
    @AppStorage("tax_rate_per_1000")   private var ratePerThousand: Double = BudgetStages.current?.townWide?.rate ?? 72.487


    // MARK: - Cached data (Council Scorecard)
    @AppStorage("council_scorecard_fetched_campaign_snapshots_json")  private var fetchedSnapshotsJSON: String  = ""
    @AppStorage("council_scorecard_previous_campaign_snapshots_json") private var previousSnapshotsJSON: String = ""
    @AppStorage("council_scorecard_filings_last_updated_iso")         private var filingsLastUpdatedISO: String  = ""
    @AppStorage("council_scorecard_user_ratings_json")                private var userRatingsJSON: String        = ""

    // MARK: - State
    @State private var showClearFilingsConfirm  = false
    @State private var showClearRatingsConfirm  = false
    @State private var clearedFilings           = false
    @State private var clearedRatings           = false
    @Environment(\.colorScheme) private var scheme

    private var budgetMode: BudgetAudienceMode {
        BudgetAudienceMode(rawValue: budgetModeRaw) ?? .resident
    }

    // MARK: - Body

    var body: some View {
        List {
            displaySection
            myPropertySection
            dataSection
            accessibilityTipsSection
            independenceSection
            aboutSection
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .background(RiverheadTheme.backgroundGradient.ignoresSafeArea())
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.large)
        .tint(RiverheadTheme.accent)
        .confirmationDialog(
            "Clear cached campaign filings?",
            isPresented: $showClearFilingsConfirm,
            titleVisibility: .visible
        ) {
            Button("Clear Filings Cache", role: .destructive) {
                fetchedSnapshotsJSON  = ""
                previousSnapshotsJSON = ""
                filingsLastUpdatedISO = ""
                clearedFilings = true
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes downloaded NY Open Data campaign-finance snapshots. Use Refresh on the Council Scorecard to re-fetch.")
        }
        .confirmationDialog(
            "Clear your scorecard ratings?",
            isPresented: $showClearRatingsConfirm,
            titleVisibility: .visible
        ) {
            Button("Clear My Ratings", role: .destructive) {
                userRatingsJSON = ""
                clearedRatings = true
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes only the grades you personally assigned to board members. App-supplied grades are not affected.")
        }
    }

    // MARK: - Sections

    private var displaySection: some View {
        Section {
            // Appearance (color scheme)
            Picker(selection: $colorSchemeRaw) {
                Text("System").tag("system")
                Text("Light").tag("light")
                Text("Dark").tag("dark")
            } label: {
                Label("Appearance", systemImage: "circle.lefthalf.filled")
            }
            .accessibilityLabel("Appearance setting")
            .accessibilityHint("Choose between system default, always light, or always dark mode.")

            // Budget detail level
            VStack(alignment: .leading, spacing: 6) {
                Label("Budget detail level", systemImage: "slider.horizontal.3")
                    .font(.subheadline.weight(.semibold))
                    .accessibilityLabel("Budget detail level setting")

                Picker("Budget detail level", selection: $budgetModeRaw) {
                    ForEach(BudgetAudienceMode.allCases) { mode in
                        Text(mode.label).tag(mode.rawValue)
                    }
                }
                .pickerStyle(.segmented)
                .accessibilityLabel("Budget detail level")
                .accessibilityHint("Resident shows plain-language summaries. Expert shows full numbers and analysis.")

                Text(budgetMode == .resident
                     ? "Plain-language summaries — recommended for most residents."
                     : "Full numbers, detailed analysis, and source trails.")
                    .font(.caption)
                    .foregroundStyle(.muted)
                    .accessibilityHidden(true)
            }
            .padding(.vertical, 4)
        } header: {
            Text("Display")
        } footer: {
            Text("Appearance overrides the system setting just for this app. Budget detail level can also be changed from the toolbar inside the Budget tab.")
        }
    }

    private var myPropertySection: some View {
        Section {
            // Assessed value
            VStack(alignment: .leading, spacing: 4) {
                Label("Assessed value", systemImage: "house.fill")
                    .font(.subheadline.weight(.semibold))
                    .accessibilityHidden(true)

                HStack {
                    Text("Assessed value")
                        .foregroundStyle(.muted)
                    Spacer()
                    TextField("e.g., 46300", value: $assessedValue, format: .number)
                        .keyboardType(.decimalPad)
                        .multilineTextAlignment(.trailing)
                        .frame(width: 130)
                        .accessibilityLabel("Assessed value in dollars")
                        .accessibilityHint("Enter the assessed value printed on your tax bill, not the market value.")
                }
            }

            // Exemptions
            HStack {
                Text("Exemptions")
                    .foregroundStyle(.muted)
                Spacer()
                TextField("e.g., 0", value: $exemptions, format: .number)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 130)
                    .accessibilityLabel("Exemptions amount in dollars")
                    .accessibilityHint("Enter the assessed value your bill exempts from the Town tax, such as a veteran or senior exemption. Leave out STAR, which lowers school taxes only.")
            }

            // Tax rate
            HStack {
                Text("Town tax rate (per $1,000)")
                    .foregroundStyle(.muted)
                Spacer()
                TextField("e.g., 72.487", value: $ratePerThousand, format: .number)
                    .keyboardType(.decimalPad)
                    .multilineTextAlignment(.trailing)
                    .frame(width: 130)
                    .accessibilityLabel("Town tax rate per thousand dollars of assessed value")
                    .accessibilityHint("The \(String(BudgetStages.currentYear ?? 2027)) adopted town-wide rate is \(String(format: "%.3f", BudgetStages.current?.townWide?.rate ?? 72.487)) per thousand dollars.")
            }

            // Live estimate
            let net = max(0, assessedValue - exemptions)
            let estimate = net / 1_000 * ratePerThousand
            HStack {
                Label("Estimated Town tax", systemImage: "dollarsign.circle.fill")
                    .foregroundStyle(RiverheadTheme.accent)
                Spacer()
                Text(estimate, format: .currency(code: "USD"))
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(RiverheadTheme.accent)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Estimated Town tax: \(estimate.formatted(.currency(code: "USD")))")
        } header: {
            Text("My Property")
        } footer: {
            Text("These values are shared with the My Taxes screen. Until you change it, the assessed value is the median one-family home’s on the \(String(AssessmentRollSummary.rollYear)) final roll. Always verify with your actual tax bill.")
        }
    }

    private var dataSection: some View {
        Section {
            // Google Analytics for Firebase counts app usage; Google Mobile Ads
            // shows the banners after Google's consent flow. Neither uses the
            // advertising identifier without App Tracking Transparency
            // permission.
            Label {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Usage analytics and ads")
                    Text("This app uses Google Analytics for Firebase to count which screens are used, and shows Google banner ads. Neither uses your device's ad identifier unless you allow tracking. You can change that in iOS Settings > Privacy & Security > Tracking.")
                        .font(.caption)
                        .foregroundStyle(.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            } icon: {
                Image(systemName: "hand.raised.slash")
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Usage analytics and ads. This app uses Google Analytics for Firebase to count which screens are used, and shows Google banner ads. Neither uses your device's ad identifier unless you allow tracking.")

            // Campaign filings cache
            Button {
                showClearFilingsConfirm = true
            } label: {
                HStack {
                    Label(
                        clearedFilings ? "Filings cache cleared" : "Clear campaign filings cache",
                        systemImage: clearedFilings ? "checkmark.circle.fill" : "arrow.counterclockwise.circle"
                    )
                    .foregroundStyle(clearedFilings ? .inkGreen : .primary)
                    Spacer()
                    if !fetchedSnapshotsJSON.isEmpty {
                        Text("Cached")
                            .font(.caption)
                            .foregroundStyle(.muted)
                    }
                }
            }
            .accessibilityLabel("Clear campaign filings cache")
            .accessibilityHint("Removes downloaded NY Open Data campaign finance snapshots. Use Refresh on the Council Scorecard to re-download.")
            .disabled(clearedFilings)

            // User ratings
            Button {
                showClearRatingsConfirm = true
            } label: {
                Label(
                    clearedRatings ? "Your ratings cleared" : "Clear my scorecard ratings",
                    systemImage: clearedRatings ? "checkmark.circle.fill" : "star.slash"
                )
                .foregroundStyle(clearedRatings ? .inkGreen : .primary)
            }
            .accessibilityLabel("Clear my Council Scorecard ratings")
            .accessibilityHint("Removes only the grades you personally assigned. App-supplied grades are not affected.")
            .disabled(clearedRatings)

            // Last filings update
            if !filingsLastUpdatedISO.isEmpty {
                HStack {
                    Label("Last filings refresh", systemImage: "clock")
                        .foregroundStyle(.muted)
                    Spacer()
                    Text(filingsLastUpdatedISO.prefix(10))
                        .font(.caption)
                        .foregroundStyle(.muted)
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Last campaign filings refresh: \(filingsLastUpdatedISO.prefix(10))")
            }
        } header: {
            Text("Data & Privacy")
        } footer: {
            Text("Your property values, scorecard ratings, and cached filings stay on this device. Google Analytics for Firebase records which screens are used, with no account or name attached. Google's ad SDK serves the banner ads under Google's privacy policy, after asking for consent where the law requires it. Campaign-finance data is fetched directly from NY Open Data (data.ny.gov).")
        }
    }

    private var accessibilityTipsSection: some View {
        Section {
            settingsTip(
                icon: "textformat.size",
                title: "Text size",
                detail: "This app respects your iOS text-size setting. Go to Settings → Display & Brightness → Text Size to adjust."
            )
            settingsTip(
                icon: "circle.lefthalf.filled",
                title: "Increase Contrast",
                detail: "Enable Settings → Accessibility → Display & Text Size → Increase Contrast for sharper borders and higher-contrast colors."
            )
            settingsTip(
                icon: "speaker.wave.2.fill",
                title: "VoiceOver",
                detail: "Buttons, sliders and section titles have names it can read. Enable it in Settings → Accessibility → VoiceOver. No one has tried every screen with it yet."
            )
            settingsTip(
                icon: "hand.raised.fill",
                title: "Reduce Motion",
                detail: "Enable Settings → Accessibility → Motion → Reduce Motion to minimize animations."
            )
            AccessibilityHelpLink()
        } header: {
            Text("Accessibility")
        } footer: {
            Text("Accessibility preferences are managed by iOS. Changes apply immediately across all apps.")
        }
    }

    private var independenceSection: some View {
        Section {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "hand.raised.fill")
                    .font(.title3)
                    .foregroundStyle(RiverheadTheme.accent)
                    .accessibilityHidden(true)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Political Independence")
                        .font(.subheadline.weight(.semibold))
                    Text("This app is not endorsed by, financed by, affiliated with, or produced on behalf of any political campaign, candidate, political party, political action committee, or elected official. It is an independent, community-built civic tool. No candidate or campaign has paid for, directed, or approved any content in this app.")
                        .font(.footnote)
                        .foregroundStyle(.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .padding(.vertical, 4)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Political Independence. This app is not endorsed by, financed by, affiliated with, or produced on behalf of any political campaign, candidate, political party, political action committee, or elected official.")
        } header: {
            Text("Independence Disclaimer")
        }
    }

    private var aboutSection: some View {
        Section("About") {
            NavigationLink { AboutAppView() } label: {
                Label("About This App", systemImage: "info.circle")
                    .accessibilityLabel("About This App")
            }

            HStack {
                Text("Version")
                    .foregroundStyle(.muted)
                Spacer()
                Text(appVersion)
                    .foregroundStyle(.muted)
            }
            .accessibilityElement(children: .combine)
            .accessibilityLabel("App version \(appVersion)")
        }
    }

    // MARK: - Helpers

    private func settingsTip(icon: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.subheadline)
                .foregroundStyle(RiverheadTheme.accent)
                .frame(width: 22)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(.vertical, 2)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(title). \(detail)")
    }

    private var appVersion: String {
        let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "—"
        let build   = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "—"
        return "\(version) (\(build))"
    }
}

#Preview {
    NavigationStack {
        SettingsView()
    }
}
