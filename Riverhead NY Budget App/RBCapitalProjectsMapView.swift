//
//  RBCapitalProjectsMapView.swift
//  Riverhead NY Budget App
//
//  Capital projects: the downtown Town Square on a map, with a sheet of its agreement,
//  borrowing and documents, and the website's pages on what the Town has spent.
//
//  The Town Square is the only project placed here. Add another only from an official
//  record, and never an example: this screen once listed one, with a budget, as if it
//  were the Town's.
//

import SwiftUI
import MapKit

@MainActor
struct RBCapitalProjectsMapView: View {
    @State private var showingTownSquare = false
    @State private var position: MapCameraPosition = .region(Self.downtown)

    /// 117 East Main Street, where the Town Square site begins, as the Census Bureau's
    /// address finder places it.
    private static let townSquare = CLLocationCoordinate2D(latitude: 40.91735, longitude: -72.66064)
    private static let downtown = MKCoordinateRegion(
        center: townSquare,
        span: MKCoordinateSpan(latitudeDelta: 0.012, longitudeDelta: 0.012)
    )

    /// The website's pages on capital spending, in the app's own list of pages.
    static let spendingPages: [BudgetLiveRoute] = ["/capital-spending/", "/capital-debt/", "/town-square/"]
        .compactMap { path in BudgetLiveParityCatalog.orderedRoutes.first { $0.path == path } }

    var body: some View {
        List {
            Section {
                Text("The Town Square is the one project on this map. For what the Town has spent on all of its capital projects, year by year, open the pages at the end.")
                    .font(.subheadline)
                    .foregroundStyle(.muted)
            }
            mapSection
            projectSection
            spendingSection
        }
        .navigationTitle("Capital Projects")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showingTownSquare) {
            TownSquareDetailSheet()
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    withMotionAnimation(.snappy) { position = .region(Self.downtown) }
                } label: {
                    Image(systemName: "scope")
                }
                .accessibilityLabel("Center the map on the Town Square")
            }
        }
    }

    private var mapSection: some View {
        Section("Map") {
            Map(position: $position) {
                Annotation("Town Square", coordinate: Self.townSquare, anchor: .center) {
                    Button { showingTownSquare = true } label: {
                        Image(systemName: "building.2.crop.circle.fill")
                            .font(.title)
                            .foregroundStyle(RiverheadTheme.accent)
                            .background(RiverheadTheme.Surface.card, in: Circle())
                            .frame(minWidth: 44, minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Town Square. Open its details.")
                }
            }
            .frame(height: 260)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
    }

    private var projectSection: some View {
        Section("Project") {
            Button { showingTownSquare = true } label: {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Riverhead Town Square Project")
                        .font(.subheadline.weight(.semibold))
                    Text(TownSquareCoreTerms.townSchedule)
                        .font(.caption)
                        .foregroundStyle(.muted)
                    Text("The Town is selling the hotel’s land to the developer for \(homeDollars(TownSquareCoreTerms.purchasePrice)), under the agreement of \(TownSquareCoreTerms.mdaExecutionMonthYear).")
                        .font(.caption)
                        .foregroundStyle(.muted)
                }
                .padding(.vertical, 4)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint("Opens the agreement, the borrowing and the documents.")
        }
    }

    private var spendingSection: some View {
        Section("What the Town has spent") {
            ForEach(Self.spendingPages) { route in
                NavigationLink {
                    parityDestination(for: route)
                } label: {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(route.title)
                            .font(.subheadline.weight(.semibold))
                        Text(route.detail)
                            .font(.caption)
                            .foregroundStyle(.muted)
                    }
                    .padding(.vertical, 2)
                }
            }
        }
    }
}

// MARK: - Detail

private struct TownSquareDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    var body: some View {
        NavigationStack {
            List {
                Section("Project") {
                    Text("Riverhead Town Square Project")
                        .font(.title3.weight(.semibold))
                    Text(TownSquareCoreTerms.townSchedule)
                        .foregroundStyle(.muted)
                    Text("App summary based on executed agreements and Town financial reports.")
                        .font(.footnote)
                        .foregroundStyle(.muted)
                    Text("East Main Street, on the Peconic riverfront")
                        .font(.footnote)
                        .foregroundStyle(.muted)
                }

                Section("Town Square snapshot") {
                    Text("Town Square now has both official executed-MDA terms and a later reported construction-phase scope, so the project should not be read as only a land-acquisition deal.")
                        .font(.footnote)
                        .foregroundStyle(.muted)

                    LabeledContent("Reported full project cost") {
                        Text(TownSquareCoreTerms.currentReportedProjectCost, format: .currency(code: "USD"))
                    }
                    LabeledContent("Reported program") {
                        Text("Latest hotel proposal: \(TownSquareCoreTerms.latestHotelProposalRooms) rooms, \(TownSquareCoreTerms.latestHotelProposalStories) stories")
                    }
                    LabeledContent("Official MDA program") {
                        Text("Up to \(TownSquareCoreTerms.hotelRoomsMax) hotel rooms + \(TownSquareCoreTerms.condoUnits) condos")
                    }
                    LabeledContent("Purchase price") {
                        Text(TownSquareCoreTerms.purchasePrice, format: .currency(code: "USD"))
                    }
                    LabeledContent("Down payment (5%)") {
                        Text(TownSquareCoreTerms.downPaymentAmount, format: .currency(code: "USD"))
                    }
                    LabeledContent("Listed grant credits") {
                        Text(TownSquareCoreTerms.totalGrantCommitments, format: .currency(code: "USD"))
                    }
                    LabeledContent("O&M obligation") {
                        Text("\(TownSquareCoreTerms.townSquareOMAnnualFee.currency0)/yr x \(TownSquareCoreTerms.townSquareOMTermYears)y")
                    }
                }

                Section("Debt timeline") {
                    Text("Audited statements and the 2024 Annual Financial Report update show that Town Square has been financed through BAN activity, not just discussed as a future concept.")
                        .font(.footnote)
                        .foregroundStyle(.muted)

                    Text("2022 audited statements: the Town refunded \(TownSquareCoreTerms.refundedBANsDuring2022.currency0) of BANs for acquisition and improvement of land for the downtown Town Square project.")
                        .font(.subheadline)

                    Text("2024 AFR: one Town Square BAN issued \(TownSquareCoreTerms.townSquareBANIssueDate2021) and maturing \(TownSquareCoreTerms.townSquareBANMaturityDate2025) carried a \(TownSquareCoreTerms.outstandingBANBalance2024.currency0) ending balance after \(TownSquareCoreTerms.principalPaidOnOutstandingBAN2024.currency0) of principal paid in 2024.")
                        .font(.subheadline)

                    Text("2024 AFR: a separate Town Square BAN issued \(TownSquareCoreTerms.retiredTownSquareBANIssueDate2021) and maturing \(TownSquareCoreTerms.retiredTownSquareBANMaturityDate2024) ended 2024 at zero after \(TownSquareCoreTerms.retiredTownSquareBAN2024.currency0) of principal retired.")
                        .font(.subheadline)
                }

                Section("Fund balance impact") {
                    Text("If the Town chooses to pay more of Town Square from reserves instead of debt, the General Fund cushion falls immediately.")
                        .font(.footnote)
                        .foregroundStyle(.muted)

                    Text("The policy benchmark used elsewhere in the app is a 15% minimum General Fund reserve. If a Town Square appropriation would reduce projected fund balance below that level, the Town Board should approve that draw by resolution.")
                        .font(.subheadline)

                    Text("That is the core budget question for this project: does the Town fund it with debt service over time, or with an immediate reserve draw that weakens fund balance?")
                        .font(.subheadline)
                }

                Section("Town Square analysis") {
                    NavigationLink("BAN + lease impact (calculator)") {
                        TownSquareBANImpactView(accent: .inkIndigo)
                    }
                    NavigationLink("Q&E budget math") {
                        RBTownSquareQEBudgetMathView()
                    }
                    NavigationLink("Sweetheart deal audit") {
                        RBTownSquareSweetheartDealAuditView()
                    }
                }

                Section("Source documents") {
                    openButton("Downtown Revitalization Projects (Town hub)", TownSquareCoreTerms.downtownRevitalizationHubURL.absoluteString)
                    openButton("Downtown Revitalization Efforts (Town page)", TownSquareCoreTerms.downtownRevitalizationEffortsURL.absoluteString)
                    openButton("Historic Downtown / Peconic River Corridor (Town page)", TownSquareCoreTerms.historicDowntownPeconicRiverCorridorURL.absoluteString)
                    openButton("Planning Department (Town page)", TownSquareCoreTerms.planningDepartmentURL.absoluteString)
                    openButton("Town Square Q&E Documents (Town PDF)", TownSquareCoreTerms.qeDocumentsURL.absoluteString)
                    openButton("Town Square Q&E Presentation (Town PDF)", TownSquareCoreTerms.qePresentationURL.absoluteString)
                    openButton("Master Developer Agreement (Town PDF)", TownSquareCoreTerms.mdaPublicURL.absoluteString)
                    openButton("Vision Plan (Town PDF)", TownSquareCoreTerms.downtownVisionPlanURL.absoluteString)
                    openButton("Final Pattern Book (Town PDF)", TownSquareCoreTerms.downtownPatternBookURL.absoluteString)
                    openButton("Railroad Avenue TOD Plan (Town PDF)", TownSquareCoreTerms.railroadTODPlanURL.absoluteString)
                    openButton("Railroad Avenue TOD RFQ, 2021, closed (Town PDF)", TownSquareCoreTerms.railroadTODRFQURL.absoluteString)
                    openButton("First Mile / Last Mile Pilot Study (Town PDF)", TownSquareCoreTerms.firstMileLastMileStudyURL.absoluteString)
                    openButton("East Main Street Urban Renewal Plan (Town PDF)", TownSquareCoreTerms.eastMainUrbanRenewalPlanURL.absoluteString)
                    openButton("2024 Annual Financial Report Update (Town PDF)", TownSquareCoreTerms.annualFinancialReport2024URL.absoluteString)
                    openButton("Financial Reports (Town hub)", TownSquareCoreTerms.financialReportsURL.absoluteString)
                    openButton("Groundbreaking coverage (News-Review)", TownSquareCoreTerms.groundbreakingArticleURL.absoluteString)
                }
            }
            .navigationTitle("Details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
    }

    private func openButton(_ title: String, _ urlString: String) -> some View {
        Button(title) {
            if let url = URL(string: urlString) {
                openURL(url)
            }
        }
    }
}

private extension Double {
    var currency0: String {
        let nf = SharedFormatters.currency0
        return nf.string(from: NSNumber(value: self)) ?? "$0"
    }
}
