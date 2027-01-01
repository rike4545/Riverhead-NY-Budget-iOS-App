import SwiftUI

// MARK: - Canonical web payroll contracts

private enum PayrollParityDataClient {
    private static let pagesRoot = "https://rike4545.github.io/Riverhead-NY-Budget-Web-App/data/"
    private static let rawRoot = "https://raw.githubusercontent.com/rike4545/Riverhead-NY-Budget-Web-App/main/web/public/data/"

    static func load<T: Decodable & Sendable>(_ relativePath: String, as type: T.Type = T.self) async throws -> T {
        var lastError: Error?
        for root in [pagesRoot, rawRoot] {
            guard let url = URL(string: root + relativePath) else { continue }
            do {
                let (data, response) = try await URLSession.shared.data(from: url)
                guard let http = response as? HTTPURLResponse,
                      (200..<300).contains(http.statusCode) else { continue }
                return try JSONDecoder().decode(T.self, from: data)
            } catch {
                lastError = error
            }
        }
        throw lastError ?? URLError(.badServerResponse)
    }
}

private struct PayrollRecordsDocument: Decodable, Sendable {
    struct Citation: Decodable, Sendable {
        let title: String
        let url: String
    }

    let count: Int?
    /// Union and pay-class codes to the names a resident would recognise. The
    /// web page keeps its own hardcoded copy of this map; reading the published
    /// one means ours cannot fall out of step with the ETL that produces it.
    let unionLabels: [String: String]?
    /// The ETL's own legend for the abbreviated record keys. `fields["k"]` is
    /// the authoritative order of the `k` array — "[longevity,
    /// holiday/differential, stipends, buy-outs, retro]" — which
    /// `PayrollParityRecord.otherComponents` maps to labels *by position*. If
    /// the web ever reorders that array, the positional mapping would quietly
    /// relabel buy-outs as stipends, so the published legend is shown beside
    /// the breakdown rather than left to be discovered.
    let fields: [String: String]?
    /// What the Town's export does and does not contain. Carried because the
    /// page is about named people's pay and the caveat belongs beside it.
    let note: String?
    let source: Citation?
    let records: [PayrollParityRecord]
}

/// Where a job title or department comes from when it isn't the year's own payroll report's, in the website's words.
/// `flags` is a record's "i": lower case, carried from the person's other years; upper case, from the Town Board's
/// records of the year. `resolution` is its "q": the votes behind a title that isn't simply the January list's. "L" is
/// for two jobs in a year, the first from the list and the other from a vote.
enum PayrollFieldSource {
    static func title(flags: String?, resolution: String? = nil) -> String? {
        if let resolution, !resolution.isEmpty {
            return flags?.contains("L") == true ? "Jan. list, Res. \(resolution)" : "Res. \(resolution)"
        }
        return source(of: "t", in: flags)
    }

    static func department(flags: String?) -> String? { source(of: "d", in: flags) }

    private static func source(of field: String, in flags: String?) -> String? {
        guard let flags else { return nil }
        if flags.contains(field.uppercased()) { return "Jan. list" }
        return flags.contains(field) ? "carried" : nil
    }
}

private struct PayrollPayComponent: Identifiable, Sendable {
    let key: String
    let label: String
    let amount: Double
    var id: String { key }
}

private struct PayrollParityRecord: Decodable, Identifiable, Sendable {
    let y: Int
    let n: String
    /// The person's later name, on a year whose report writes it another way: an earlier surname, or no middle initial.
    let w: String?
    let d: String
    let t: String
    let c: String
    let u: String
    let r: Double
    let o: Double
    let g: Double
    let k: [Double]?
    let i: String?
    let q: String?
    /// The payroll report's own title, where it is another job: the report gives the one on file when the Town made it.
    let x: String?
    /// 1 for someone whose jobs since 2009 are all on the website's /job-history/.
    let l: Int?

    var id: String { "\(y)|\(n)" }
    var person: String { w ?? n }
    var other: Double { rounded(g - r - o) }
    var titleSource: String? { PayrollFieldSource.title(flags: i, resolution: q) }
    var departmentSource: String? { PayrollFieldSource.department(flags: i) }
    /// "Lifeguard · Res. 2018-425", or the title alone when it is the year's own payroll report's.
    var markedTitle: String { marked(t, titleSource) }
    var markedDepartment: String { marked(d, departmentSource) }

    private func marked(_ value: String, _ source: String?) -> String {
        source.map { "\(value) · \($0)" } ?? value
    }

    var otherComponents: [PayrollPayComponent] {
        let labels: [(String, String)] = [
            ("longevity", "Longevity"),
            ("holiday", "Holiday & shift differential"),
            ("stipend", "Stipends & allowances"),
            ("buyout", "Leave & termination buy-outs"),
            ("retro", "Retroactive pay")
        ]
        let values = k ?? []
        var result: [PayrollPayComponent] = []
        var namedTotal = 0.0

        for (index, metadata) in labels.enumerated() {
            guard index < values.count else { continue }
            let amount = rounded(values[index])
            namedTotal += amount
            if amount != 0 {
                result.append(.init(key: metadata.0, label: metadata.1, amount: amount))
            }
        }

        let miscellaneous = rounded(other - namedTotal)
        if abs(miscellaneous) >= 1 {
            result.append(.init(key: "misc", label: "Other pay & adjustments", amount: miscellaneous))
        }
        return result
    }

    private func rounded(_ value: Double) -> Double {
        (value * 100).rounded() / 100
    }
}

/// One employee, with every year the Town paid them, newest first. The Town's reports write some names two ways, such as with
/// a new surname, and those years are one person's.
private struct PayrollPerson: Identifiable, Sendable {
    let name: String
    let years: [PayrollParityRecord]

    var id: String { name }
    /// The other ways the reports write the name.
    var otherNames: [String] { Array(Set(years.map(\.n)).subtracting([name])).sorted() }
    var hasTownService: Bool { years.contains { $0.l == 1 } }

    func paid(in year: Int) -> PayrollParityRecord? { years.first { $0.y == year } }

    static func all(in records: [PayrollParityRecord]) -> [PayrollPerson] {
        Dictionary(grouping: records, by: \.person).map { name, rows in
            PayrollPerson(name: name, years: rows.sorted { $0.y > $1.y })
        }
    }
}

/// Every job someone has held since 2009, with its dates and votes, on the website.
private func townServiceURL(_ name: String) -> URL? {
    var link = URLComponents(string: "https://rike4545.github.io/Riverhead-NY-Budget-Web-App/job-history/")
    link?.queryItems = [URLQueryItem(name: "q", value: name)]
    return link?.url
}

private struct TownServiceLink: View {
    let name: String
    var title = "Full Town service since 2009"

    var body: some View {
        if let url = townServiceURL(name) {
            NavigationLink {
                WebContentView(url: url, title: "Town service")
            } label: {
                Label(title, systemImage: "person.text.rectangle")
            }
        }
    }
}

/// The figures that come first in a list of people, with everything else about the person behind "See details". New York law
/// makes a public employee's name, title and pay public; leaving the rest until it is asked for is a courtesy to them.
private struct DetailsOnRequest<Figures: View, Details: View>: View {
    @ViewBuilder let figures: Figures
    @ViewBuilder let details: Details
    @State private var isOpen = false

    var body: some View {
        DisclosureGroup(isExpanded: $isOpen) {
            details
        } label: {
            VStack(alignment: .leading, spacing: 4) {
                figures
                Text(isOpen ? "Hide details" : "See details")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(RiverheadTheme.accent)
            }
            .padding(.vertical, 2)
        }
    }
}

private struct AuthorizedSalaryDocument: Decodable, Sendable {
    let source: Source
    let year: Int
    let note: String
    let count: Int
    let totalAuthorized: Double
    let byGroup: [GroupRollup]
    let records: [AuthorizedSalaryRecord]

    struct Source: Decodable, Sendable { let title: String; let url: String }
    struct GroupRollup: Decodable, Identifiable, Sendable {
        let group: String
        let headcount: Int
        let authorized: Double
        var id: String { group }
    }
}

private struct AuthorizedSalaryRecord: Decodable, Identifiable, Sendable {
    let name: String
    let grade: String
    let title: String
    let department: String?
    let group: String
    let resolution: String?
    let annual: Double
    let hourly: Double?
    let isStipend: Bool
    let actualYear: Int?
    let actualRegular: Double?
    let actualOvertime: Double?
    let actualGross: Double?

    var id: String { "\(name)|\(title)|\(group)|\(annual)" }
}

private struct SalaryComparisonDocument: Decodable, Sendable {
    let source: Source
    let note: String
    let summary: Summary
    let records: [SalaryRaiseRecord]

    struct Source: Decodable, Sendable { let title: String; let url: String }
    struct Summary: Decodable, Sendable {
        let count2026: Int
        let matched: Int
        /// People with a yearly salary in both years, and positions the Board gave a new title.
        let compared: Int?
        let raised: Int
        let promotions: Int
        let retitled: Int?
        let totalRaise: Double
        let avgRaise: Double
        let medianRaisePct: Double?
        /// The web page's precomputed top 15 raises. Decoded so this document
        /// accounts for everything the ETL publishes, but deliberately not
        /// rendered: `records` carries every row, and this screen already lets
        /// a resident sort the full list by raise or by percent. A fixed
        /// fifteen would be strictly less than what the native view offers,
        /// and a second ranking on the same screen could disagree with the
        /// first after a filter.
        let topRaises: [TopRaise]?
    }

    struct TopRaise: Decodable, Identifiable, Sendable {
        let name: String
        let title2026: String
        let annual2025: Double?
        let annual2026: Double
        let raise: Double
        let raisePct: Double
        let promoted: Bool
        var id: String { name + "|" + title2026 }
    }
}

private struct SalaryRaiseRecord: Decodable, Identifiable, Sendable {
    let name: String
    let title2026: String
    let title2025: String?
    let department: String
    let group: String
    let annual2026: Double
    let annual2025: Double?
    let raise: Double?
    let raisePct: Double?
    let promoted: Bool?
    let comparable: Bool
    /// What the vote behind a change of job did, "promoted" or "reclassified", with the day it took effect and its number.
    let how: String?
    let changed: String?
    let resolution: String?

    var id: String { "\(name)|\(title2026)|\(group)" }
    /// "Promotion", "New title" or "Transfer", for a change of job.
    var move: String? { promoted == true ? "Promotion" : how == "reclassified" ? "New title" : how == "transferred" ? "Transfer" : nil }
    /// ", +4.2%", or nothing where there is no percentage.
    var percentWords: String {
        raisePct.map { ", \($0 > 0 ? "+" : "")\($0.formatted(.number.precision(.fractionLength(1))))%" } ?? ""
    }
    /// "Promoted January 5, 2026, by Resolution 2026-1", from the vote behind a change of job.
    var changeWords: String? {
        guard let how, let changed, let resolution else { return nil }
        let did = how == "reclassified" ? "Job reclassified" : how.capitalized
        return "\(did) \(longDate(changed)), by Resolution \(resolution)"
    }
}

// MARK: - Hub

@MainActor
struct NativePayrollParityView: View {
    private let seeThroughNYSearch = URL(string: "https://www.seethroughny.net/payrolls/towns")!
    private let seeThroughNYNotes = URL(string: "https://www.seethroughny.net/data-notes/municipal/")!
    private let titlesAndPromotions = URL(string: "https://rike4545.github.io/Riverhead-NY-Budget-Web-App/job-history/")!
    private let privacyRules = URL(string: "https://rike4545.github.io/Riverhead-NY-Budget-Web-App/payroll/#privacy")!

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Label("Actual pay and authorized salary are different records", systemImage: "checkmark.seal.fill")
                        .font(.headline)
                        .foregroundStyle(RiverheadTheme.brandTeal)
                    Text("Actual pay is what appeared in the Town payroll record. Authorized salary is the Board-set base rate. Overtime, longevity, retroactive pay, stipends, and separation payouts can make actual gross pay higher.")
                        .font(.subheadline)
                        .foregroundStyle(.muted)
                }
                .padding(.vertical, 4)
            }

            Section("Payroll records") {
                NavigationLink {
                    NativePayrollExplorerView()
                } label: {
                    payrollRow("Employees & Pay", "What the Town paid each person, by year · 2018–2025", "person.text.rectangle.fill")
                }

                NavigationLink {
                    NativeAuthorizedSalaryView()
                } label: {
                    payrollRow("Authorized Salary", "Board-set base pay · 2025 & 2026", "checkmark.seal.fill")
                }

                NavigationLink {
                    NativeSalaryRaisesView()
                } label: {
                    payrollRow("Raises 2025 → 2026", "Matched authorized salary changes, and the vote behind each promotion", "arrow.up.right.circle.fill")
                }

                NavigationLink {
                    WebContentView(url: titlesAndPromotions, title: "Titles and promotions")
                } label: {
                    payrollRow("Titles and Promotions", "Who has held which Town job since 2009, on the website", "person.crop.circle.badge.checkmark")
                }
            }

            Section("Analysis") {
                NavigationLink {
                    OvertimeStaffingView()
                } label: {
                    payrollRow("Overtime & Staffing", "Overtime pressure and police staffing patterns", "clock.badge.exclamationmark")
                }

                NavigationLink {
                    SeparationPayView()
                } label: {
                    payrollRow("Separation Pay", "Unused leave liabilities and departure costs", "person.crop.circle.badge.minus")
                }

                NavigationLink {
                    PoliceStepScheduleView()
                } label: {
                    payrollRow("Police Pay Steps", "How PBA step increases work", "figure.walk.motion")
                }

                NavigationLink {
                    PayAndInflationView()
                } label: {
                    payrollRow("Pay and Inflation", "Town raises beside prices and private companies’ raises, and every salary to look up", "cart.fill")
                }
            }

            // The website's /payroll/#privacy, in short.
            Section("What’s public, and what we leave out") {
                Text("New York’s Freedom of Information Law makes a public employee’s name, title and pay public. It also protects personal details. So each list starts with what the Town paid, and the rest opens when you choose “See details.” Home addresses, phone numbers, payroll file numbers and anything medical are left out.")
                    .font(.caption)
                    .foregroundStyle(.muted)
                    .padding(.vertical, 2)
                NavigationLink {
                    WebContentView(url: privacyRules, title: "What’s public")
                } label: {
                    Label("What the law says, and how to ask for a correction", systemImage: "hand.raised.fill")
                }
            }

            // The same note as the website's /payroll/#seethroughny. Link only: no figure of SeeThroughNY's is copied.
            Section("Another place to look up public pay") {
                VStack(alignment: .leading, spacing: 6) {
                    Text("SeeThroughNY has only part of a town’s payroll")
                        .font(.body.weight(.semibold))
                    Text("SeeThroughNY, run by the Empire Center, is a public search of government pay across New York. Its town figures come from the State retirement system, so they count only pay that goes toward a State pension. By its own notes, it leaves out anyone who retired during the year and retirees who came back to work. Most part-time and seasonal staff choose whether to join the retirement system, so some of them may be missing too. Its year runs from April through March.")
                        .font(.caption)
                        .foregroundStyle(.muted)
                    Text("It helps when you want a year before 2018, another town or a school district. The records in this app come from the Town itself and are more complete.")
                        .font(.caption)
                        .foregroundStyle(.muted)
                }
                .padding(.vertical, 2)
                Link("Search town pay on SeeThroughNY", destination: seeThroughNYSearch)
                Link("SeeThroughNY’s notes on town pay", destination: seeThroughNYNotes)
            }

            Section("Source") {
                Text("Actual earnings come from the Town of Riverhead Gross Earnings reports. Authorized salaries and the 2025→2026 comparison come from the same web ETL contracts used by Riverhead Budget Live. The native overtime and separation analyses use the shared 2018–2025 payroll bundle generated from that pipeline.")
                    .font(.caption)
                    .foregroundStyle(.muted)
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Payroll")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func payrollRow(_ title: String, _ detail: String, _ symbol: String) -> some View {
        Label {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.body.weight(.semibold))
                Text(detail).font(.caption).foregroundStyle(.muted)
            }
        } icon: {
            Image(systemName: symbol).foregroundStyle(RiverheadTheme.accent)
        }
    }
}

// MARK: - Actual earnings

private enum PayrollActualSort: String, CaseIterable, Identifiable {
    case total = "Total pay"
    case overtime = "Overtime"
    case name = "Name"
    var id: String { rawValue }
}

/// A union or group code in words, as the website has it. The published labels cover the unions; the rest aren't unions.
private func groupName(_ code: String, _ unionLabels: [String: String]) -> String {
    if let label = unionLabels[code], !label.isEmpty { return label }
    return ["NON": "Not in a union", "APT": "Appointed", "CON": "Individual contract", "": "Not in the report"][code] ?? code
}

/// What the Town paid each person, by year, in two steps. The list has only the totals. "See details" opens the person's Town
/// service and what each year's pay was made of. The website's Employees & Pay works the same way.
@MainActor
struct NativePayrollExplorerView: View {
    @State private var people: [PayrollPerson] = []
    /// Newest first.
    @State private var years: [Int] = []
    @State private var unionLabels: [String: String] = [:]
    @State private var exportNote: String?
    @State private var exportSource: PayrollRecordsDocument.Citation?
    @State private var otherPayLegend: String?
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var selectedYear: Int?
    @State private var selectedUnion = "All"
    @State private var selectedDepartment = "All"
    @State private var sort: PayrollActualSort = .total
    @State private var searchText = ""

    private var query: String { searchText.trimmingCharacters(in: .whitespacesAndNewlines) }
    /// The year the summary is for, and the one "Total pay" and "Overtime" sort by.
    private var shownYear: Int { selectedYear ?? years.first ?? 2025 }
    private var isEveryone: Bool { selectedUnion == "All" && selectedDepartment == "All" && query.isEmpty }

    private func matches(_ row: PayrollParityRecord, of person: PayrollPerson, query: String) -> Bool {
        if let selectedYear, row.y != selectedYear { return false }
        if selectedUnion != "All" && row.u != selectedUnion { return false }
        if selectedDepartment != "All" && row.d != selectedDepartment { return false }
        return query.isEmpty || "\(person.name) \(row.n) \(row.t) \(row.d)".localizedCaseInsensitiveContains(query)
    }

    /// A search or a filter picks people by any year they match, or by the year chosen. Every total in view then shows.
    private var found: [PayrollPerson] {
        let words = query
        let list = people.filter { person in person.years.contains { matches($0, of: person, query: words) } }
        guard sort != .name else { return list }
        let year = shownYear, byOvertime = sort == .overtime
        // Someone the Town didn't pay that year goes last.
        func figure(_ person: PayrollPerson) -> Double {
            guard let row = person.paid(in: year) else { return -Double.infinity }
            return byOvertime ? row.o : row.g
        }
        let ranked: [(person: PayrollPerson, figure: Double)] = list.map { ($0, figure($0)) }
        let sorted = ranked.sorted { first, second in
            if first.figure == second.figure { return first.person.name < second.person.name }
            return first.figure > second.figure
        }
        return sorted.map { $0.person }
    }

    var body: some View {
        let list = found
        List {
            if isLoading {
                Section { ProgressView("Loading the payroll records…") }
            }
            if let errorMessage {
                Section { Text(errorMessage).foregroundStyle(.inkRed).font(.footnote) }
            }
            if !people.isEmpty {
                Section {
                    Text("This is what the Town paid each person, by year: base pay, overtime and everything else, before taxes. Choose “See details” for their jobs, their dates and what the pay was made of.")
                        .font(.subheadline)
                }
                summary(of: list)
                filters
                employees(list)
                exportNotes
                recordNotes
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Employees & Pay")
        .searchable(text: $searchText, prompt: "Name, title or department")
        .task { await load() }
        .onChange(of: selectedYear) { _, _ in
            selectedUnion = "All"
            selectedDepartment = "All"
        }
    }

    @ViewBuilder
    private func summary(of list: [PayrollPerson]) -> some View {
        let year = shownYear
        let words = query
        let paid = list.compactMap { person in person.years.first { $0.y == year && matches($0, of: person, query: words) } }
        Section("In \(String(year))") {
            stat("People paid", paid.count.formatted())
            stat("Total pay", money(paid.reduce(0) { $0 + $1.g }))
            stat("Total overtime", money(paid.reduce(0) { $0 + $1.o }))
            if isEveryone && !paid.isEmpty {
                stat("Average pay", money(paid.reduce(0) { $0 + $1.g } / Double(paid.count)))
                stat("Median pay", money(median(paid.map(\.g))))
            }
        }
    }

    private var filters: some View {
        let rows = people.flatMap(\.years).filter { row in selectedYear.map { $0 == row.y } ?? true }
        let unions = Set(rows.map(\.u)).filter { !$0.isEmpty }.sorted()
        let departments = Set(rows.map(\.d)).filter { !$0.isEmpty }.sorted()
        return Section("Filters") {
            Picker("Year", selection: $selectedYear) {
                Text("All years").tag(nil as Int?)
                ForEach(years, id: \.self) { Text(String($0)).tag($0 as Int?) }
            }
            Picker("Union or group", selection: $selectedUnion) {
                Text("All").tag("All")
                ForEach(unions, id: \.self) { Text(verbatim: groupName($0, unionLabels)).tag($0) }
            }
            Picker("Department", selection: $selectedDepartment) {
                Text("All").tag("All")
                ForEach(departments, id: \.self) { Text(verbatim: $0).tag($0) }
            }
            Picker("Sort", selection: $sort) {
                ForEach(PayrollActualSort.allCases) { Text($0.rawValue).tag($0) }
            }
        }
    }

    private func employees(_ list: [PayrollPerson]) -> some View {
        let columns = selectedYear.map { [$0] } ?? years
        return Section(list.count == 1 ? "1 person" : "\(list.count.formatted()) people") {
            if list.isEmpty {
                Text("No one matches.").foregroundStyle(.muted)
            }
            ForEach(list) { person in
                NavigationLink {
                    NativePayrollPersonView(person: person, openYear: selectedYear, unionLabels: unionLabels)
                } label: {
                    PayrollPersonRow(person: person, years: columns, overtimeYear: sort == .overtime ? shownYear : nil)
                }
            }
        }
    }

    @ViewBuilder
    private var exportNotes: some View {
        if exportNote != nil || exportSource != nil {
            Section("What this export contains") {
                if let exportNote {
                    Text(verbatim: exportNote)
                        .font(.caption)
                        .foregroundStyle(.muted)
                }
                if let exportSource {
                    if let url = URL(string: exportSource.url) {
                        Link(destination: url) {
                            Text(verbatim: exportSource.title)
                                .font(.caption)
                        }
                    } else {
                        Text(verbatim: exportSource.title)
                            .font(.caption)
                            .foregroundStyle(.muted)
                    }
                }
            }
        }
    }

    private var recordNotes: some View {
        Section("Record notes") {
            Text("Regular is base salary or wages. Overtime is premium pay for extra hours. Other pay is gross minus regular minus overtime and can include longevity, holiday or shift differential, stipends, retroactive pay, and leave or termination buy-outs. A title is the job held that year, and someone who changed jobs during it has both. The Town’s payroll report has titles and departments only from 2022 on, and gives the title on file when the report was made. So a title marked ‘Jan. list’ is from the salary list the Town Board adopted that January, and one marked ‘Res.’ from the resolution with that number: a promotion or new job later in the year, or someone the list leaves out, such as a lifeguard. A field marked ‘carried’ is from the person’s other years, where the record supports it. Where nothing settles a title, it is blank.")
                .font(.caption)
                .foregroundStyle(.muted)
            Text("Someone whose name the reports write two ways, such as with a new surname, has one row.")
                .font(.caption)
                .foregroundStyle(.muted)

            if let otherPayLegend {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Other pay, as the published export defines it")
                        .font(.caption2.weight(.semibold))
                    Text(verbatim: otherPayLegend)
                        .font(.caption2)
                        .foregroundStyle(.muted)
                }
            }
        }
    }

    private func load() async {
        guard people.isEmpty else { return }
        do {
            let document: PayrollRecordsDocument = try await PayrollParityDataClient.load("payroll/records.json")
            adopt(document)
        } catch {
            if let bundled = await Task.detached(priority: .userInitiated, operation: { Self.loadBundledPayroll() }).value {
                adopt(bundled)
                errorMessage = "Using the bundled payroll snapshot because the current web record could not be reached."
            } else {
                errorMessage = "Could not load the canonical payroll records. \(error.localizedDescription)"
            }
        }
        isLoading = false
    }

    /// The labels, note and source are optional in the payload: an older bundled snapshot can
    /// predate them, and a required field the snapshot lacks would throw in
    /// loadBundledPayroll's `try?` and take the whole offline path down
    /// silently. Absent simply means the screen shows codes and no caveat.
    private func adopt(_ document: PayrollRecordsDocument) {
        people = PayrollPerson.all(in: document.records)
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        years = Set(document.records.map(\.y)).sorted(by: >)
        unionLabels = document.unionLabels ?? [:]
        exportNote = document.note
        exportSource = document.source
        otherPayLegend = document.fields?["k"]
    }

    /// Decodes the ~840 KB bundled snapshot; called off the main thread.
    private nonisolated static func loadBundledPayroll() -> PayrollRecordsDocument? {
        guard let url = Bundle.main.url(forResource: "payroll-records", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(PayrollRecordsDocument.self, from: data)
    }

    private func median(_ values: [Double]) -> Double {
        let sorted = values.sorted(), middle = sorted.count / 2
        guard !sorted.isEmpty else { return 0 }
        return sorted.count.isMultiple(of: 2) ? (sorted[middle - 1] + sorted[middle]) / 2 : sorted[middle]
    }

    private func stat(_ label: String, _ value: String) -> some View {
        LabeledContent(label, value: value)
    }
}

/// Someone's name and what the Town paid them each year, newest first.
private struct PayrollPersonRow: View {
    let person: PayrollPerson
    let years: [Int]
    /// Set when the list is sorted by overtime, which is part of that year's total.
    let overtimeYear: Int?
    @ScaledMetric(relativeTo: .caption) private var cell: CGFloat = 72

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(verbatim: person.name).font(.subheadline.weight(.semibold))
                Spacer(minLength: 8)
                Text("See details")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(RiverheadTheme.accent)
            }
            if let overtimeYear {
                Text("Overtime in \(String(overtimeYear)): \(money(person.paid(in: overtimeYear)?.o ?? 0))")
                    .font(.caption.monospacedDigit().weight(.semibold))
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: cell), spacing: 8, alignment: .leading)], alignment: .leading, spacing: 4) {
                ForEach(years, id: \.self) { year in
                    let paid = person.paid(in: year)
                    VStack(alignment: .leading, spacing: 0) {
                        Text(String(year))
                            .font(.caption2)
                            .foregroundStyle(.muted)
                        Text(paid.map { money($0.g) } ?? "—")
                            .font(.caption.monospacedDigit())
                            .accessibilityLabel(paid.map { money($0.g) } ?? "not paid")
                    }
                }
            }
        }
        .padding(.vertical, 2)
    }
}

/// "See details": someone's Town service, then what each year's pay was made of.
@MainActor
private struct NativePayrollPersonView: View {
    let person: PayrollPerson
    let unionLabels: [String: String]
    @State private var openYears: Set<Int>

    init(person: PayrollPerson, openYear: Int?, unionLabels: [String: String]) {
        self.person = person
        self.unionLabels = unionLabels
        _openYears = State(initialValue: Set([openYear ?? person.years.first?.y].compactMap { $0 }))
    }

    private var hasMarks: Bool { person.years.contains { $0.titleSource != nil || $0.departmentSource != nil } }

    var body: some View {
        List {
            Section("Town service") {
                if person.hasTownService {
                    TownServiceLink(name: person.name, title: "Every job since 2009, with its dates and votes")
                } else {
                    Text("The Town Board’s staff lists and votes since 2009 give no job history for this person, as for most summer, recreation and appointed-board members. The job payroll had them in is under each year below.")
                        .font(.caption)
                        .foregroundStyle(.muted)
                }
                if !person.otherNames.isEmpty {
                    Text("Also in the records as \(person.otherNames.joined(separator: "; ")).")
                        .font(.caption)
                        .foregroundStyle(.muted)
                }
            }

            Section("What each year’s pay was made of") {
                ForEach(person.years) { row in
                    DisclosureGroup(isExpanded: isOpen(row.y)) {
                        parts(of: row)
                    } label: {
                        HStack(alignment: .firstTextBaseline) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text(String(row.y)).font(.subheadline.weight(.semibold))
                                Text(verbatim: row.t.isEmpty ? "Job not on record" : row.t)
                                    .font(.caption)
                                    .foregroundStyle(.muted)
                            }
                            Spacer(minLength: 8)
                            Text(money(row.g)).font(.subheadline.monospacedDigit().weight(.semibold))
                        }
                    }
                }
            }

            if hasMarks {
                Section("Where the titles and departments come from") {
                    Text("What is marked isn’t from the Town’s payroll report for that year. ‘Jan. list’ is the salary list the Town Board adopted that January. ‘Res.’ is the number of the Board resolution that names the job. A field marked ‘carried’ is from the person’s other years, where the record supports it. Where the report gives another title, it is the one on file when the Town made it.")
                        .font(.caption)
                        .foregroundStyle(.muted)
                }
            }
        }
        .navigationTitle(person.name)
        .navigationBarTitleDisplayMode(.inline)
    }

    @ViewBuilder
    private func parts(of row: PayrollParityRecord) -> some View {
        LabeledContent("Job", value: row.t.isEmpty ? "Not on record" : row.markedTitle)
        if let onFile = row.x { LabeledContent("Title in the payroll report", value: onFile) }
        LabeledContent("Department", value: row.d.isEmpty ? "Not on record" : row.markedDepartment)
        LabeledContent("Group", value: groupName(row.u, unionLabels))
        LabeledContent("Regular pay", value: money(row.r))
        LabeledContent("Overtime", value: money(row.o))
        ForEach(row.otherComponents) { component in
            LabeledContent(component.label, value: money(component.amount))
        }
        LabeledContent("Total pay", value: money(row.g)).fontWeight(.semibold)
    }

    private func isOpen(_ year: Int) -> Binding<Bool> {
        Binding(
            get: { openYears.contains(year) },
            set: { opens in
                if opens { openYears.insert(year) } else { openYears.remove(year) }
            }
        )
    }
}

// MARK: - Authorized salaries

private enum AuthorizedSalarySort: String, CaseIterable, Identifiable {
    case annual = "Authorized salary"
    case actual = "Actual pay"
    case gap = "Actual over authorized"
    case name = "Name"
    var id: String { rawValue }
}

@MainActor
private struct NativeAuthorizedSalaryView: View {
    @State private var year = 2025
    @State private var document: AuthorizedSalaryDocument?
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var searchText = ""
    @State private var selectedGroup = "All"
    @State private var sort: AuthorizedSalarySort = .annual

    private var filtered: [AuthorizedSalaryRecord] {
        guard let document else { return [] }
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        var rows = document.records.filter {
            (selectedGroup == "All" || $0.group == selectedGroup)
            && (query.isEmpty || "\($0.name) \($0.title)".lowercased().contains(query))
        }
        rows.sort {
            switch sort {
            case .annual: return $0.annual > $1.annual
            case .actual: return ($0.actualGross ?? -1) > ($1.actualGross ?? -1)
            case .gap: return (($0.actualGross ?? -.infinity) - $0.annual) > (($1.actualGross ?? -.infinity) - $1.annual)
            case .name: return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }
        }
        return rows
    }

    private var filteredAuthorizedBase: Double {
        filtered.filter { !$0.isStipend }.reduce(0) { $0 + $1.annual }
    }

    var body: some View {
        List {
            Section("Salary year") {
                Picker("Year", selection: $year) {
                    Text("2025").tag(2025)
                    Text("2026").tag(2026)
                }
                .pickerStyle(.segmented)
            }

            if isLoading { Section { ProgressView("Loading authorized salary schedule…") } }
            if let errorMessage { Section { Text(errorMessage).foregroundStyle(.inkRed).font(.footnote) } }

            if let document {
                Section("Summary") {
                    stat("Positions", "\(document.count)")
                    stat("Total authorized base", money(document.totalAuthorized))
                    stat("Matched to actual pay", "\(document.records.filter { $0.actualGross != nil }.count) of \(document.count)")
                    if let actualYear = document.records.compactMap(\.actualYear).first {
                        stat("Actual pay year", String(actualYear))
                    }
                }

                Section("Authorized salary by group") {
                    ForEach(document.byGroup) { group in
                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Text(group.group).font(.subheadline.weight(.semibold))
                                Spacer()
                                Text(money(group.authorized)).font(.subheadline.monospacedDigit().weight(.semibold))
                            }
                            Text("\(group.headcount) positions")
                                .font(.caption2)
                                .foregroundStyle(.muted)
                        }
                    }
                }

                Section("Filters") {
                    Picker("Group", selection: $selectedGroup) {
                        Text("All").tag("All")
                        ForEach(document.byGroup) { Text("\($0.group) (\($0.headcount))").tag($0.group) }
                    }
                    Picker("Sort", selection: $sort) {
                        ForEach(AuthorizedSalarySort.allCases) { Text($0.rawValue).tag($0) }
                    }
                    LabeledContent("Authorized base in view", value: money(filteredAuthorizedBase))
                }

                Section("Positions") {
                    ForEach(filtered) { row in
                        DetailsOnRequest {
                            Text("\(row.name)\(row.isStipend ? " (stipend)" : "")").font(.subheadline.weight(.semibold))
                            HStack {
                                Text("Authorized \(money(row.annual))")
                                Spacer()
                                if let actual = row.actualGross {
                                    Text("Paid\(row.actualYear.map { " in \($0)" } ?? "") \(money(actual))")
                                } else {
                                    Text("No pay record matched")
                                }
                            }
                            .font(.caption.monospacedDigit())
                            if let actual = row.actualGross {
                                Text("Difference \(signedMoney(actual - row.annual))")
                                    .font(.caption.monospacedDigit().weight(.semibold))
                                    .foregroundStyle(actual >= row.annual ? RiverheadTheme.brandCoral : RiverheadTheme.brandTeal)
                            }
                        } details: {
                            LabeledContent("Job", value: row.title)
                            LabeledContent("Group", value: row.group)
                            if !row.grade.isEmpty { LabeledContent("Pay group and step", value: row.grade) }
                            if let overtime = row.actualOvertime, overtime != 0 {
                                LabeledContent("Overtime\(row.actualYear.map { " in \($0)" } ?? "")", value: money(overtime))
                            }
                            TownServiceLink(name: row.name)
                        }
                    }
                }

                Section("Source") {
                    Text(document.note).font(.caption).foregroundStyle(.muted)
                    Text("Authorized salary is Board-set base pay. Actual gross can include overtime, longevity, stipends, retroactive pay, and buy-outs. A position with no match could be a new hire or a name that could not be linked to the payroll record.")
                        .font(.caption)
                        .foregroundStyle(.muted)
                    if let url = URL(string: document.source.url) {
                        Link(document.source.title, destination: url).font(.caption.weight(.semibold))
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Authorized Salary")
        .searchable(text: $searchText, prompt: "Search name or title")
        .task(id: year) { await loadYear() }
    }

    private func loadYear() async {
        isLoading = true
        errorMessage = nil
        selectedGroup = "All"
        do {
            document = try await PayrollParityDataClient.load("salary/authorized-\(year).json")
        } catch {
            document = nil
            errorMessage = "Could not load the \(year) salary schedule. \(error.localizedDescription)"
        }
        isLoading = false
    }

    private func stat(_ label: String, _ value: String) -> some View { LabeledContent(label, value: value) }
}

// MARK: - Raises

private enum RaiseFilter: String, CaseIterable, Identifiable {
    case raised = "Raises"
    case promotions = "Promotions"
    case all = "All 2026"
    var id: String { rawValue }
}

private enum RaiseSort: String, CaseIterable, Identifiable {
    case raise = "Raise dollars"
    case percent = "Raise percent"
    case salary = "2026 salary"
    case name = "Name"
    var id: String { rawValue }
}

@MainActor
private struct NativeSalaryRaisesView: View {
    @State private var document: SalaryComparisonDocument?
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var searchText = ""
    @State private var selectedGroup = "All"
    @State private var filter: RaiseFilter = .raised
    @State private var sort: RaiseSort = .raise

    private var groups: [String] {
        guard let document else { return [] }
        return Array(Set(document.records.map(\.group).filter { !$0.isEmpty })).sorted()
    }

    private var filtered: [SalaryRaiseRecord] {
        guard let document else { return [] }
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        var rows = document.records.filter { row in
            if selectedGroup != "All" && row.group != selectedGroup { return false }
            switch filter {
            case .raised:
                guard row.comparable, (row.raise ?? 0) > 1 else { return false }
            case .promotions:
                guard row.promoted == true else { return false }
            case .all:
                break
            }
            return query.isEmpty || "\(row.name) \(row.title2026)".lowercased().contains(query)
        }
        rows.sort {
            switch sort {
            case .raise: return ($0.raise ?? -.infinity) > ($1.raise ?? -.infinity)
            case .percent: return ($0.raisePct ?? -.infinity) > ($1.raisePct ?? -.infinity)
            case .salary: return $0.annual2026 > $1.annual2026
            case .name: return $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending
            }
        }
        return rows
    }

    var body: some View {
        List {
            if isLoading { Section { ProgressView("Loading 2025 → 2026 salary comparison…") } }
            if let errorMessage { Section { Text(errorMessage).foregroundStyle(.inkRed).font(.footnote) } }

            if let document {
                Section("Summary") {
                    stat("Got a raise", "\(document.summary.raised) of \(document.summary.compared ?? document.summary.matched)")
                    stat("Promotions", "\(document.summary.promotions)")
                    if let retitled = document.summary.retitled { stat("New titles", "\(retitled)") }
                    stat("Total of raises", money(document.summary.totalRaise))
                    stat("Average raise", money(document.summary.avgRaise))
                    if let median = document.summary.medianRaisePct {
                        stat("Typical raise", String(format: "%.1f%% median", median))
                    }
                }

                Section("Filters") {
                    Picker("Show", selection: $filter) {
                        Text("Raises (\(document.summary.raised))").tag(RaiseFilter.raised)
                        Text("Promotions (\(document.summary.promotions))").tag(RaiseFilter.promotions)
                        Text("All 2026 (\(document.summary.count2026))").tag(RaiseFilter.all)
                    }
                    Picker("Group", selection: $selectedGroup) {
                        Text("All groups").tag("All")
                        ForEach(groups, id: \.self) { Text($0).tag($0) }
                    }
                    Picker("Sort", selection: $sort) {
                        ForEach(RaiseSort.allCases) { Text($0.rawValue).tag($0) }
                    }
                }

                Section("2025 → 2026 positions") {
                    ForEach(filtered) { row in
                        DetailsOnRequest {
                            HStack {
                                Text(row.name).font(.subheadline.weight(.semibold))
                                if let move = row.move {
                                    Text(move)
                                        .font(.system(.caption2, weight: .bold))
                                        .foregroundStyle(RiverheadTheme.brandGold)
                                }
                            }
                            HStack {
                                if row.comparable, let prior = row.annual2025 {
                                    Text("2025 \(money(prior))")
                                } else {
                                    Text("2025 n/a")
                                }
                                Text("2026 \(money(row.annual2026))")
                                Spacer()
                                if row.comparable, let raise = row.raise {
                                    Text("\(signedMoney(raise))\(row.percentWords)")
                                        .foregroundStyle(raise > 0 ? RiverheadTheme.brandCoral : raise < 0 ? RiverheadTheme.brandTeal : .muted)
                                }
                            }
                            .font(.caption.monospacedDigit())
                        } details: {
                            LabeledContent("Job in 2026", value: row.title2026)
                            if let before = row.title2025, before != row.title2026 {
                                LabeledContent("Job in 2025", value: before)
                            }
                            if !row.group.isEmpty { LabeledContent("Group", value: row.group) }
                            if let change = row.changeWords { LabeledContent("What changed", value: change) }
                            TownServiceLink(name: row.name)
                        }
                    }
                }

                Section("Source") {
                    Text(document.note).font(.caption).foregroundStyle(.muted)
                    Text("A raise here is the change in Board-authorized base salary, with raises voted the same night as each January list. It excludes overtime and stipends. People without a comparable full-time 2025 salary show n/a rather than an invented percentage.")
                        .font(.caption)
                        .foregroundStyle(.muted)
                    if let url = URL(string: document.source.url) {
                        Link(document.source.title, destination: url).font(.caption.weight(.semibold))
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Raises 2025 → 2026")
        .searchable(text: $searchText, prompt: "Search name or title")
        .task { await load() }
    }

    private func load() async {
        guard document == nil else { return }
        do {
            document = try await PayrollParityDataClient.load("salary/comparison-2025-2026.json")
        } catch {
            errorMessage = "Could not load the salary comparison. \(error.localizedDescription)"
        }
        isLoading = false
    }

    private func stat(_ label: String, _ value: String) -> some View { LabeledContent(label, value: value) }
}

private func money(_ value: Double) -> String {
    value.formatted(.currency(code: "USD").precision(.fractionLength(0)))
}

/// "January 5, 2026" from "2026-01-05".
private func longDate(_ iso: String) -> String {
    let months = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
    let parts = iso.split(separator: "-").compactMap { Int($0) }
    return parts.count == 3 && (1...12).contains(parts[1]) ? "\(months[parts[1] - 1]) \(parts[2]), \(parts[0])" : iso
}

private func signedMoney(_ value: Double) -> String {
    let prefix = value > 0 ? "+" : value < 0 ? "−" : ""
    return prefix + money(abs(value))
}
