//
//  DepartmentsView.swift
//  Riverhead NY Budget App
//
//  Community-built directory of Town departments.
//  Unofficial helper: links to public resources only.
//

import SwiftUI

// MARK: - Model

struct RHDepartment: Identifiable {
    let id = UUID()
    let name: String
    let summary: String

    /// Display string (may include extension)
    let phoneDisplay: String?
    /// Digits-only dial target (no extension)
    let phoneDial: String?

    let website: URL?
    let email: String?
    let systemImage: String

    /// Optional: show a contextual budget tool link for relevant departments.
}

// MARK: - View

@MainActor
struct DepartmentsView: View {
    @Environment(\.openURL) private var openURL

    private let departments: [RHDepartment] = [
        RHDepartment(
            name: "Supervisor’s Office / Town Board",
            summary: "Town-wide leadership, meetings, and local laws.",
            phoneDisplay: "631-727-3200 x655",
            phoneDial: "6317273200",
            website: URL(string: "https://www.townofriverheadny.gov/"),
            email: nil,
            systemImage: "person.2.circle"
        ),

        RHDepartment(
            name: "Budget & Finance",
            summary: "Budget questions, financial reports, and fiscal administration.",
            phoneDisplay: "631-727-3200",
            phoneDial: "6317273200",
            website: URL(string: "https://www.townofriverheadny.gov/"),
            email: nil,
            systemImage: "chart.pie.fill"
        ),

        RHDepartment(
            name: "Clerk’s Office",
            summary: "Records, marriage licenses, FOIL requests, and meeting agendas.",
            phoneDisplay: "631-727-3200",
            phoneDial: "6317273200",
            website: URL(string: "https://www.townofriverheadny.gov/Directory.aspx?DID=9"),
            email: nil,
            systemImage: "doc.text.fill"
        ),
        RHDepartment(
            name: "Tax Receiver",
            summary: "Property tax payments, receipts, and basic bill questions.",
            phoneDisplay: "631-727-3200",
            phoneDial: "6317273200",
            website: URL(string: "https://www.townofriverheadny.gov/Directory.aspx?DID=19"),
            email: nil,
            systemImage: "dollarsign.circle.fill"
        ),
        RHDepartment(
            name: "Building & Code Enforcement",
            summary: "Permits, inspections, and property maintenance code issues.",
            phoneDisplay: "631-727-3200 x213",
            phoneDial: "6317273200",
            website: URL(string: "https://www.townofriverheadny.gov/Directory.aspx?DID=7"),
            email: nil,
            systemImage: "hammer.fill"
        ),
        RHDepartment(
            name: "Planning Department",
            summary: "Planning, zoning, and development projects.",
            phoneDisplay: "631-727-3200",
            phoneDial: "6317273200",
            website: URL(string: "https://www.townofriverheadny.gov/Directory.aspx?DID=13"),
            email: nil,
            systemImage: "map.fill"
        ),
        RHDepartment(
            name: "Highway Department",
            summary: "Road maintenance, snow removal, and related issues.",
            phoneDisplay: "631-727-3200 x228",
            phoneDial: "6317273200",
            website: URL(string: "https://www.townofriverheadny.gov/Directory.aspx?DID=21"),
            email: nil,
            systemImage: "car.fill"
        ),
        RHDepartment(
            name: "Sanitation / Garbage",
            summary: "Collection schedules, transfer station, and disposal info.",
            phoneDisplay: "631-727-3200",
            phoneDial: "6317273200",
            website: URL(string: "https://www.townofriverheadny.gov/220/Sanitation"),
            email: nil,
            systemImage: "trash.fill"
        ),
        RHDepartment(
            name: "Parks & Recreation",
            summary: "Parks, beaches, programs, and seasonal events.",
            phoneDisplay: "631-727-3200 x205",
            phoneDial: "6317273200",
            website: URL(string: "https://www.townofriverheadny.gov/203/Parks-Recreation"),
            email: nil,
            systemImage: "figure.walk"
        ),
        RHDepartment(
            name: "Police Department",
            summary: "Emergency response, non-emergency assistance, and records.",
            phoneDisplay: "631-727-4500 (non-emergency)",
            phoneDial: "6317274500",
            website: URL(string: "https://www.townofriverheadny.gov/165/Police-Department"),
            email: nil,
            systemImage: "shield.lefthalf.fill"
        )
    ]

    var body: some View {
        PageScroll("Town departments", topic: .board, intro: "The office to call for each kind of question, with its phone number and its page on the Town’s website.") {
            ForEach(departments) { dept in
                PageCard {
                    HStack(alignment: .top, spacing: 12) {
                        BudgetLiveTopicIcon(systemImage: dept.systemImage, topic: .board)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(dept.name)
                                .font(.headline)
                                .foregroundStyle(RiverheadTheme.title)
                                .accessibilityAddTraits(.isHeader)
                            Text(dept.summary)
                                .font(.subheadline)
                                .foregroundStyle(RiverheadTheme.textBody)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                    }
                    HStack(spacing: 10) {
                        if let dial = dept.phoneDial, let url = URL(string: "tel://\(dial)"), let number = dept.phoneDisplay {
                            action(number, symbol: "phone.fill", spoken: "Call \(dept.name), \(number)") { openURL(url) }
                        }
                        if let website = dept.website {
                            action("Website", symbol: "safari", spoken: "\(dept.name) on the Town’s website") { openURL(website) }
                        }
                    }
                }
            }
            SourceNote("From the Town’s own directory. Check it there before you go: [townofriverheadny.gov](https://www.townofriverheadny.gov/Directory.aspx).")
        }
    }

    private func action(_ title: String, symbol: String, spoken: String, perform: @escaping () -> Void) -> some View {
        Button(action: perform) {
            Label(title, systemImage: symbol)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(RiverheadTheme.link)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
                .padding(.horizontal, 12)
                .frame(minHeight: 38)
                .background(RiverheadTheme.insetFill, in: Capsule())
                .overlay(Capsule().strokeBorder(RiverheadTheme.infoLine, lineWidth: 1))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(spoken)
    }
}

// MARK: - Preview

#Preview {
    NavigationStack {
        DepartmentsView()
    }
}
