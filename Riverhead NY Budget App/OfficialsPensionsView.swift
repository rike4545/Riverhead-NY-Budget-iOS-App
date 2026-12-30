//
//  OfficialsPensionsView.swift
//  Riverhead NY Budget App
//
//  Elected officials who also collect a public pension — a transparent,
//  sourced review of every current Town of Riverhead elected official.
//

import SwiftUI

struct OfficialsPensionsView: View {
    private enum PensionStatus: Equatable {
        case pension, unconfirmed, active, none, review

        var label: String {
            switch self {
            case .pension: return "Collects a public pension"
            case .unconfirmed: return "Public-service background — pension status not confirmed"
            case .active: return "Career public employee — still working"
            case .none: return "No public pension identified"
            case .review: return "Not yet reviewed"
            }
        }

        var color: Color {
            switch self {
            case .pension: return RiverheadTheme.brandCoral
            case .unconfirmed: return RiverheadTheme.brandGold
            case .active: return RiverheadTheme.brandSky
            case .none: return RiverheadTheme.brandMint
            case .review: return .muted
            }
        }
    }

    private struct Official: Identifiable {
        let id = UUID()
        let name: String
        let office: String
        let party: String
        let status: PensionStatus
        let background: String
        let pension: String
        let sources: String
    }

    private let officials: [Official] = [
        .init(
            name: "James M. Wooten",
            office: "Town Clerk",
            party: "R",
            status: .pension,
            background: "Retired Riverhead Town police officer on 7/4/2005 (retired after 23 years) and a former Town Councilman (12 years, term-limited).",
            pension: "Collects a New York State Police & Fire Retirement System (PFRS) pension. The Empire Center's SeeThroughNY reported it at about $45,556 in 2015, while he was serving on the Town Board; SeeThroughNY reports it at $48,454 in 2025.",
            sources: "RiverheadLOCAL, “Former councilman James Wooten returns to Riverhead Town Hall” (Dec. 2020) · Riverhead News-Review, “Town Board member calls for a raise” (Dec. 2015) — cites SeeThroughNY pension of $45,556 · Empire Center, SeeThroughNY pension database — James M Wooten, Town of Riverhead, NYS Police and Fire Retirement System, retirement date 7/4/2005, $48,454 (2025)."
        ),
        .init(
            name: "Denise Merrifield",
            office: "Councilwoman",
            party: "R",
            status: .pension,
            background: "Retired January 2, 2018, after about 30 years as a Suffolk County prosecutor — Assistant District Attorney, 11 years in the Homicide Bureau, and Deputy Bureau Chief of the Child Abuse & Domestic Violence Bureau. Now also an adjunct law professor.",
            pension: "As a 30-year county employee who retired January 2, 2018, she collects a New York State & Local Employees' Retirement System (ERS) pension. SeeThroughNY reported it at $99,818 in 2025.",
            sources: "Rocky Point Rotary, “From Courtroom to Council: Denise Merrifield’s Path to Leadership” · Committee to Elect Denise Merrifield — candidate biography · Empire Center, SeeThroughNY pension database — Denise M Merrifield, retirement date 1/2/2018, $99,818 (2025)."
        ),
        .init(
            name: "Timothy C. Hubbard",
            office: "Former Town Supervisor (2024–2025); previously an 8-year Councilman",
            party: "R",
            status: .pension,
            background: "A 32-year career with the Riverhead Town Police Department, retiring 12/28/2014 as a Detective 1st Grade. Served 8 years as Town Councilman, then was sworn in as the Town's 64th Supervisor on January 1, 2024. Lost the November 2025 election to Jerry Halpin by 37 votes after a recount.",
            pension: "As a retired 32-year Riverhead police officer, he collects a New York State Police & Fire Retirement System (PFRS) pension — meaning he was drawing it throughout his time as both Councilman and Supervisor. SeeThroughNY reported it at $92,195 in 2025.",
            sources: "RiverheadLOCAL, “A new day in Riverhead: Tim Hubbard… sworn in as the county seat's 64th town supervisor” (Jan. 2, 2024) · East End Beacon, “With Recount Complete, Riverhead Town Supervisor Tim Hubbard Concedes” · Dan's Papers, “Timothy Hubbard: Riverhead's Homegrown Town Supervisor” (April 2024) · Empire Center, SeeThroughNY pension database — Timothy C Hubbard, Town of Riverhead, NYS Police and Fire Retirement System, retirement date 12/28/2014, $92,195 (2025)."
        ),
        .init(
            name: "Sean M. Walter",
            office: "Town Justice",
            party: "R/C",
            status: .unconfirmed,
            background: "Attorney; a former Riverhead Deputy Town Attorney (2000s) and former Town Supervisor (elected four times, served 2010–2017). Elected Town Justice in 2020.",
            pension: "Has substantial elected and appointed public service that can earn NYS retirement credit, but he remains in public office (Town Justice) and in private law practice, so whether he is currently drawing a pension is not confirmed here.",
            sources: "RiverheadLOCAL, “Sean Walter sworn in as Riverhead town justice” (Nov. 2020) · seanwalterlaw.com — attorney biography."
        ),
        .init(
            name: "Lori M. Hulse",
            office: "Town Justice",
            party: "R",
            status: .unconfirmed,
            background: "Attorney and Town Justice since 2016. Formerly a Senior Trial Attorney in the Suffolk County District Attorney's Office (1998–2002), a deputy bureau chief in the Kings County DA's office, and an assistant town attorney in Southold.",
            pension: "Has prior public-sector legal service that can earn NYS retirement credit, but she remains a sitting judge, so whether she is currently drawing a pension is not confirmed here.",
            sources: "RiverheadLOCAL, “Lori Hulse resigns from school board to take oath as Riverhead Town justice” (Jan. 2016) · Riverhead News-Review candidate coverage."
        ),
        .init(
            name: "Mike Zaleski",
            office: "Superintendent of Highways",
            party: "R",
            status: .active,
            background: "A career Highway Department employee — about 30 years, including deputy superintendent — before being elected Superintendent in 2021. Named a 2024 Public Servant of the Year.",
            pension: "Still an active public employee, so he is building toward a pension rather than collecting one.",
            sources: "Riverhead News-Review, “2024 Public Servants of the Year: Mike Zaleski and the Riverhead Highway Department.”"
        ),
        .init(
            name: "Laurie A. Zaneski",
            office: "Receiver of Taxes",
            party: "R",
            status: .active,
            background: "Worked in the Receiver of Taxes office beginning in 2003 (and as deputy before that), then elected Receiver of Taxes in 2012.",
            pension: "Still an active public employee, so she is building toward a pension rather than collecting one.",
            sources: "Riverhead News-Review / RiverheadLOCAL receiver-of-taxes candidate coverage (2019, 2023)."
        ),
        .init(
            name: "Jerry (Jerome) Halpin",
            office: "Supervisor",
            party: "D",
            status: .none,
            background: "Pastor of North Shore Christian Church for about 22 years and roughly 30 years in non-profit leadership; a political newcomer with no prior government-employee career. Cut his own supervisor salary in his first act in office.",
            pension: "No New York public pension identified.",
            sources: "RiverheadLOCAL, “Pastor Jerry Halpin will be sworn in as town supervisor” (Dec. 31, 2025) · Riverhead News-Review, “Jerry Halpin sworn in… slashes own salary” (Jan. 2026)."
        ),
        .init(
            name: "Kenneth Rothwell",
            office: "Councilman",
            party: "R",
            status: .none,
            background: "A licensed funeral director who owns the largest funeral business on the East End; a longtime volunteer firefighter. Private-sector career.",
            pension: "No public pension identified (a private business owner, not a government retiree).",
            sources: "RiverheadLOCAL, “Meet Riverhead Town’s new councilman, Kenneth Rothwell” (Jan. 2021)."
        ),
        .init(
            name: "Robert Kern",
            office: "Councilman",
            party: "R",
            status: .none,
            background: "Owns a marketing and branding company; former operations manager at Martha Clara Vineyards and past president of the Riverhead Chamber of Commerce. Private-sector career.",
            pension: "No public pension identified.",
            sources: "Riverhead News-Review / Patch candidate profiles — Bob Kern (2021, 2025)."
        ),
        .init(
            name: "Joann Waski",
            office: "Councilwoman",
            party: "R",
            status: .none,
            background: "President of Peconic Abstract, Inc., a Riverhead title-insurance company. Private-sector career. (Her husband is a retired Riverhead police detective — a separate household matter, not her pension.)",
            pension: "No public pension identified.",
            sources: "joannwaski.com — biography · Riverhead News-Review candidate coverage (2023, 2025)."
        ),
        .init(
            name: "Laverne D. Tennenberg",
            office: "Assessor (Chair)",
            party: "—",
            status: .review,
            background: "Elected member of the Board of Assessors.",
            pension: "Not researched in depth for this page.",
            sources: "Town of Riverhead — Elected Department Heads."
        ),
        .init(
            name: "Dána Brown",
            office: "Assessor",
            party: "—",
            status: .review,
            background: "Elected member of the Board of Assessors.",
            pension: "Not researched in depth for this page.",
            sources: "Town of Riverhead — Elected Department Heads."
        ),
        .init(
            name: "Meredith Lipinsky",
            office: "Assessor",
            party: "—",
            status: .review,
            background: "Elected member of the Board of Assessors.",
            pension: "Not researched in depth for this page.",
            sources: "Town of Riverhead — Elected Department Heads."
        ),
    ]

    private var orderedOfficials: [Official] {
        let rank: (PensionStatus) -> Int = { status in
            switch status {
            case .pension: return 0
            case .unconfirmed: return 1
            case .active: return 2
            case .none: return 3
            case .review: return 4
            }
        }
        return officials.sorted { rank($0.status) < rank($1.status) }
    }

    /// The list also covers a former Supervisor, who is not counted as in office.
    private var inOffice: [Official] { officials.filter { !$0.office.hasPrefix("Former") } }
    private var pensionCount: Int { inOffice.filter { $0.status == .pension }.count }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Elected Officials & Public Pensions")
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                    Text("Some of Riverhead's elected officials spent long careers in government, retired, and then served in elected office while collecting a New York State pension. This page reviews every current elected official — plus recently former ones with a notable pension story — and says plainly which ones do: a straightforward transparency question, since both the pension and the salary are public money.")
                        .font(.subheadline)
                        .foregroundStyle(.muted)
                }
                .padding(.vertical, 6)
            }

            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Label("It's legal — this is disclosure, not an accusation", systemImage: "checkmark.shield")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(RiverheadTheme.brandNavy)
                    Text("Under New York law, an elected office is generally exempt from the earnings caps (Retirement and Social Security Law §§211–212) that limit other public retirees who return to government work — so a retiree can hold elected office and keep a full pension. Several of these officials had long, decorated public-service careers.")
                        .font(.footnote)
                        .foregroundStyle(.muted)
                }
                .padding(.vertical, 4)
            }

            Section("At A Glance") {
                HStack {
                    statTile(value: "\(inOffice.count)", label: "In office now")
                    statTile(value: "\(pensionCount)", label: "Of them collect a pension", color: RiverheadTheme.brandCoral)
                    statTile(value: "2", label: "Still-active employees", color: RiverheadTheme.brandSky)
                }
                .padding(.vertical, 4)
            }

            Section("Officials") {
                ForEach(orderedOfficials) { official in
                    officialRow(official)
                }
            }

            Section("The 2026 Supervisor Election") {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Jerry Halpin leads Council Member Kenneth Rothwell, 6,779 to 6,152, in the County's unofficial count of the November 3, 2026 election. The new two-year term starts January 1, 2027. New York's move to even-year local elections put the office on the ballot just a year after the last race.")
                        .font(.subheadline)
                    Text("Sources: Suffolk County Board of Elections, unofficial results for November 3, 2026 · NYS Board of Elections, even-year local-elections guidance (2025).")
                        .font(.footnote)
                        .foregroundStyle(.muted)
                }
                .padding(.vertical, 4)
            }

            Section("Notes") {
                Text("“Not confirmed” and “not yet reviewed” do not mean an official has no pension — only that public reporting did not settle it. Anyone can look up a specific retiree on SeeThroughNY. This app is not an official legal or pension authority; verify against source documents before relying on any figure.")
                    .font(.footnote)
                    .foregroundStyle(.muted)

                Link(destination: URL(string: "https://www.seethroughny.net/pensions")!) {
                    Label("SeeThroughNY Pension Database", systemImage: "link")
                }
            }
        }
        .navigationTitle("Officials & Pensions")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func statTile(value: String, label: String, color: Color = RiverheadTheme.brandNavy) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title2.weight(.bold))
                .foregroundStyle(color)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.muted)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
    }

    private func officialRow(_ official: Official) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(official.name)
                        .font(.subheadline.weight(.bold))
                    Text(official.party == "—" ? official.office : "\(official.office) · \(official.party)")
                        .font(.caption)
                        .foregroundStyle(.muted)
                }
                Spacer()
                Text(official.status.label)
                    .font(.caption2.weight(.semibold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(official.status.color.opacity(0.15), in: Capsule())
                    .foregroundStyle(official.status.color)
            }

            Text(official.background)
                .font(.caption)
                .foregroundStyle(.primary)

            Text(official.pension)
                .font(.caption)
                .foregroundStyle(official.status == .pension ? RiverheadTheme.brandCoral : .muted)
                .fontWeight(official.status == .pension ? .semibold : .regular)

            Text("Sources: \(official.sources)")
                .font(.caption2)
                .foregroundStyle(.muted)
        }
        .padding(.vertical, 6)
    }
}

#Preview {
    NavigationStack {
        OfficialsPensionsView()
    }
}
