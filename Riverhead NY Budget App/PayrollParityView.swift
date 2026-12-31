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
    let d: String
    let t: String
    let c: String
    let u: String
    let r: Double
    let o: Double
    let g: Double
    let f: String?
    let k: [Double]?
    let i: String?
    let q: String?
    /// The payroll report's own title, where it is another job: the report gives the one on file when the Town made it.
    let x: String?
    /// 1 for someone on a January salary list since 2009, whose jobs are all on the website's /job-history/.
    let l: Int?

    var id: String { "\(y)|\(f ?? n)|\(n)" }
    var jobHistory: URL? {
        var link = URLComponents(string: "https://rike4545.github.io/Riverhead-NY-Budget-Web-App/job-history/")
        link?.queryItems = [URLQueryItem(name: "q", value: n)]
        return l == 1 ? link?.url : nil
    }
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
}

// MARK: - Hub

@MainActor
struct NativePayrollParityView: View {
    private let seeThroughNYSearch = URL(string: "https://www.seethroughny.net/payrolls/towns")!
    private let seeThroughNYNotes = URL(string: "https://www.seethroughny.net/data-notes/municipal/")!
    private let titlesAndPromotions = URL(string: "https://rike4545.github.io/Riverhead-NY-Budget-Web-App/job-history/")!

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
                    payrollRow("Employees & Pay", "Actual earnings · 2018–2025", "person.text.rectangle.fill")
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
    case gross = "Gross pay"
    case overtime = "Overtime"
    case regular = "Regular pay"
    case name = "Name"
    var id: String { rawValue }
}

@MainActor
private struct NativePayrollExplorerView: View {
    @State private var records: [PayrollParityRecord] = []
    @State private var unionLabels: [String: String] = [:]
    @State private var exportNote: String?
    @State private var exportSource: PayrollRecordsDocument.Citation?
    @State private var otherPayLegend: String?
    @State private var isLoading = true
    @State private var errorMessage: String?
    @State private var selectedYear: Int? = 2025
    @State private var selectedUnion = "All"
    @State private var selectedDepartment = "All"
    @State private var sort: PayrollActualSort = .gross
    @State private var searchText = ""

    private var years: [Int] { Array(Set(records.map(\.y))).sorted() }
    private var latestYear: Int? { years.last }

    private var yearScopedRows: [PayrollParityRecord] {
        records.filter { row in
            selectedYear.map { row.y == $0 } ?? true
        }
    }

    private var unions: [String] {
        Array(Set(yearScopedRows.map(\.u).filter { !$0.isEmpty })).sorted()
    }

    private var departments: [String] {
        Array(Set(yearScopedRows.map(\.d).filter { !$0.isEmpty })).sorted()
    }

    private var filtered: [PayrollParityRecord] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let queryDigits = query.filter(\.isNumber)

        var rows = yearScopedRows.filter { row in
            if selectedUnion != "All" && row.u != selectedUnion { return false }
            if selectedDepartment != "All" && row.d != selectedDepartment { return false }
            guard !query.isEmpty else { return true }

            let haystack = "\(row.n) \(row.t) \(row.d)".lowercased()
            if haystack.contains(query) { return true }

            guard !queryDigits.isEmpty,
                  let fileNumber = row.f?.filter(\.isNumber),
                  !fileNumber.isEmpty else { return false }
            let left = trimLeadingZeros(fileNumber)
            let right = trimLeadingZeros(queryDigits)
            return fileNumber == queryDigits
                || fileNumber == String(repeating: "0", count: max(0, fileNumber.count - queryDigits.count)) + queryDigits
                || left == right
        }

        rows.sort {
            switch sort {
            case .gross: return $0.g > $1.g
            case .overtime: return $0.o > $1.o
            case .regular: return $0.r > $1.r
            case .name: return $0.n.localizedCaseInsensitiveCompare($1.n) == .orderedAscending
            }
        }
        return rows
    }

    /// Totals over the filtered rows, computed once per render. `filtered`
    /// filters and sorts up to every payroll record, so reading it once per
    /// figure (as the summary used to, about ten times) made typing in search lag.
    private struct Stats {
        let totalGross: Double
        let totalOvertime: Double
        let averageGross: Double
        let medianGross: Double
        let currentHeadcount: Int
        let formerHeadcount: Int

        init(rows: [PayrollParityRecord], latestYear: Int?) {
            totalGross = rows.reduce(0) { $0 + $1.g }
            totalOvertime = rows.reduce(0) { $0 + $1.o }
            averageGross = rows.isEmpty ? 0 : totalGross / Double(rows.count)
            let values = rows.map(\.g).sorted()
            if values.isEmpty {
                medianGross = 0
            } else {
                let middle = values.count / 2
                medianGross = values.count.isMultiple(of: 2) ? (values[middle - 1] + values[middle]) / 2 : values[middle]
            }
            let current = latestYear.map { year in Set(rows.filter { $0.y == year }.map(\.n)).count } ?? 0
            currentHeadcount = current
            formerHeadcount = max(0, Set(rows.map(\.n)).count - current)
        }
    }

    var body: some View {
        let rows = filtered
        let stats = Stats(rows: rows, latestYear: latestYear)
        List {
            if isLoading {
                Section { ProgressView("Loading canonical payroll records…") }
            }
            if let errorMessage {
                Section { Text(errorMessage).foregroundStyle(.inkRed).font(.footnote) }
            }

            if !records.isEmpty {
                Section("Summary") {
                    if selectedYear == nil {
                        stat("Current employees (\(latestYear.map(String.init) ?? "latest"))", "\(stats.currentHeadcount)")
                        stat("Former employees", "\(stats.formerHeadcount)")
                        stat("Employee-year records", "\(rows.count)")
                    } else {
                        stat("Employees actually paid", "\(rows.count)")
                        stat("Average gross pay", money(stats.averageGross))
                        stat("Median gross pay", money(stats.medianGross))
                    }
                    stat("Total gross pay", money(stats.totalGross))
                    stat("Total overtime", money(stats.totalOvertime))
                }

                Section("Filters") {
                    Picker("Year", selection: $selectedYear) {
                        Text("All years").tag(nil as Int?)
                        ForEach(years.reversed(), id: \.self) { year in
                            Text(String(year)).tag(year as Int?)
                        }
                    }
                    Picker("Union / group", selection: $selectedUnion) {
                        Text("All").tag("All")
                        ForEach(unions, id: \.self) { Text(verbatim: unionDisplay($0)).tag($0) }
                    }
                    Picker("Department", selection: $selectedDepartment) {
                        Text("All").tag("All")
                        ForEach(departments, id: \.self) { Text($0).tag($0) }
                    }
                    Picker("Sort", selection: $sort) {
                        ForEach(PayrollActualSort.allCases) { Text($0.rawValue).tag($0) }
                    }
                }

                Section("Employees") {
                    ForEach(rows) { row in
                        NavigationLink {
                            NativePayrollRecordDetailView(row: row, groupLabel: unionDisplay(row.u))
                        } label: {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack(alignment: .firstTextBaseline) {
                                    Text(row.n).font(.subheadline.weight(.semibold))
                                    Spacer(minLength: 8)
                                    if selectedYear == nil {
                                        Text(String(row.y)).font(.caption2).foregroundStyle(.muted)
                                    }
                                }
                                if !row.t.isEmpty {
                                    Text(verbatim: row.markedTitle)
                                        .font(.caption).foregroundStyle(.muted)
                                }
                                HStack {
                                    Text("Gross \(money(row.g))")
                                    Spacer()
                                    if row.o != 0 { Text("OT \(money(row.o))") }
                                }
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.muted)
                            }
                            .padding(.vertical, 2)
                        }
                    }
                }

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

                Section("Record notes") {
                    Text("Regular is base salary or wages. Overtime is premium pay for extra hours. Other pay is gross minus regular minus overtime and can include longevity, holiday or shift differential, stipends, retroactive pay, and leave or termination buy-outs. A title is the job held that year, and someone who changed jobs during it has both. The Town’s payroll report has titles and departments only from 2022 on, and gives the title on file when the report was made. So a title marked ‘Jan. list’ is from the salary list the Town Board adopted that January, and one marked ‘Res.’ from the resolution with that number: a promotion or new job later in the year, or someone the list leaves out, such as a lifeguard. A field marked ‘carried’ is from the person’s other years, where the record supports it. Where nothing settles a title, it is blank.")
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
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Employees & Pay")
        .searchable(text: $searchText, prompt: "Name, title, department, or file #")
        .task { await load() }
        .onChange(of: selectedYear) { _, _ in
            selectedUnion = "All"
            selectedDepartment = "All"
        }
    }

    private func load() async {
        guard records.isEmpty else { return }
        do {
            let document: PayrollRecordsDocument = try await PayrollParityDataClient.load("payroll/records.json")
            records = document.records
            adopt(document)
            selectedYear = years.last
            isLoading = false
        } catch {
            if let bundled = await Task.detached(priority: .userInitiated, operation: { Self.loadBundledPayroll() }).value {
                records = bundled.records
                adopt(bundled)
                selectedYear = years.last
                errorMessage = "Using the bundled payroll snapshot because the current web record could not be reached."
            } else {
                errorMessage = "Could not load the canonical payroll records. \(error.localizedDescription)"
            }
            isLoading = false
        }
    }

    /// All three are optional in the payload: an older bundled snapshot can
    /// predate them, and a required field the snapshot lacks would throw in
    /// loadBundledPayroll's `try?` and take the whole offline path down
    /// silently. Absent simply means the screen shows codes and no caveat.
    private func adopt(_ document: PayrollRecordsDocument) {
        unionLabels = document.unionLabels ?? [:]
        exportNote = document.note
        exportSource = document.source
        otherPayLegend = document.fields?["k"]
    }

    /// "PBA" means nothing to a resident; the web page shows "Police
    /// Benevolent Association". Falls back to the raw code, which is what the
    /// web page does for a code its map does not cover.
    private func unionDisplay(_ code: String) -> String {
        guard let label = unionLabels[code], !label.isEmpty else { return code }
        return "\(code) — \(label)"
    }

    /// Decodes the ~840 KB bundled snapshot; called off the main thread.
    private nonisolated static func loadBundledPayroll() -> PayrollRecordsDocument? {
        guard let url = Bundle.main.url(forResource: "payroll-records", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(PayrollRecordsDocument.self, from: data)
    }

    private func trimLeadingZeros(_ value: String) -> String {
        let trimmed = value.drop(while: { $0 == "0" })
        return trimmed.isEmpty ? "0" : String(trimmed)
    }

    private func stat(_ label: String, _ value: String) -> some View {
        LabeledContent(label, value: value)
    }
}

private struct NativePayrollRecordDetailView: View {
    let row: PayrollParityRecord
    /// Already resolved by the list, which holds the published label map.
    let groupLabel: String

    var body: some View {
        List {
            Section("Employee") {
                LabeledContent("Name", value: row.n)
                LabeledContent("Year", value: String(row.y))
                if let file = row.f, !file.isEmpty { LabeledContent("Payroll file #", value: file) }
                if !row.t.isEmpty { LabeledContent("Title", value: row.markedTitle) }
                if let onFile = row.x { LabeledContent("Title in the payroll report", value: onFile) }
                if !row.d.isEmpty { LabeledContent("Department", value: row.markedDepartment) }
                if !row.u.isEmpty { LabeledContent("Group", value: groupLabel) }
            }

            Section("Actual pay") {
                LabeledContent("Regular", value: money(row.r))
                LabeledContent("Overtime", value: money(row.o))
                LabeledContent("Other pay", value: money(row.other))
                LabeledContent("Gross pay", value: money(row.g))
            }

            if !row.otherComponents.isEmpty {
                // SwiftUI has no Section(_ titleKey:, content:, footer:) — a string
                // title and a footer are mutually exclusive in the shorthand, so
                // the title has to move into an explicit header closure.
                Section {
                    ForEach(row.otherComponents) { component in
                        LabeledContent(component.label, value: money(component.amount))
                    }
                } header: {
                    Text("Other pay breakdown")
                } footer: {
                    Text("The named components plus any residual ‘Other pay & adjustments’ reconcile to gross minus regular minus overtime.")
                }
            }

            if row.titleSource != nil || row.departmentSource != nil {
                Section("Where the title and department come from") {
                    Text(verbatim: "What is marked above isn’t from the Town’s payroll report for \(row.y). ‘Jan. list’ is the salary list the Town Board adopted that January. ‘Res.’ is the number of the Board resolution that names the job. A field marked ‘carried’ is from the person’s other years, where the record supports it.\(row.x == nil ? "" : " The report gives another title: the one on file when the Town made it.")")
                        .font(.caption)
                        .foregroundStyle(.muted)
                }
            }

            if let url = row.jobHistory {
                Section {
                    NavigationLink {
                        WebContentView(url: url, title: "Titles and promotions")
                    } label: {
                        Label("Every job held since 2009", systemImage: "person.text.rectangle")
                    }
                }
            }
        }
        .navigationTitle(row.n)
        .navigationBarTitleDisplayMode(.inline)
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
                        VStack(alignment: .leading, spacing: 4) {
                            Text(row.name).font(.subheadline.weight(.semibold))
                            Text("\(row.title)\(row.isStipend ? " (stipend)" : "") · \(row.group)")
                                .font(.caption).foregroundStyle(.muted)
                            HStack {
                                Text("Authorized \(money(row.annual))")
                                Spacer()
                                if let actual = row.actualGross { Text("Actual \(money(actual))") }
                            }
                            .font(.caption2.monospacedDigit())
                            .foregroundStyle(.muted)

                            if let actual = row.actualGross {
                                let gap = actual - row.annual
                                HStack(spacing: 8) {
                                    Text("Actual − authorized \(signedMoney(gap))")
                                    if let overtime = row.actualOvertime, overtime != 0 {
                                        Text("incl. \(money(overtime)) OT")
                                    }
                                }
                                .font(.caption2.monospacedDigit().weight(.semibold))
                                .foregroundStyle(gap >= 0 ? RiverheadTheme.brandCoral : RiverheadTheme.brandTeal)
                            }
                        }
                        .padding(.vertical, 2)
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
                        VStack(alignment: .leading, spacing: 4) {
                            HStack {
                                Text(row.name).font(.subheadline.weight(.semibold))
                                if let move = row.move {
                                    Text(move)
                                        .font(.system(.caption2, weight: .bold))
                                        .foregroundStyle(RiverheadTheme.brandGold)
                                }
                            }
                            Text([row.title2026, row.move == nil ? nil : row.title2025.map { "was \($0)" }, row.group].compactMap { $0 }.joined(separator: " · "))
                                .font(.caption)
                                .foregroundStyle(.muted)
                            if row.move != nil, let resolution = row.resolution {
                                Text("Resolution \(resolution)\(row.changed.map { ", from \(longDate($0))" } ?? "")")
                                    .font(.caption)
                                    .foregroundStyle(.muted)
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
                                    Text(signedMoney(raise))
                                        .foregroundStyle(raise > 0 ? RiverheadTheme.brandCoral : raise < 0 ? RiverheadTheme.brandTeal : .muted)
                                }
                            }
                            .font(.caption2.monospacedDigit())

                            if row.comparable, let percent = row.raisePct {
                                Text("\(percent > 0 ? "+" : "")\(percent, specifier: "%.1f")%")
                                    .font(.caption2.monospacedDigit().weight(.semibold))
                                    .foregroundStyle(.muted)
                            }
                        }
                        .padding(.vertical, 2)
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
