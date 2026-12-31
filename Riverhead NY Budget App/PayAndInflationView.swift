//
//  PayAndInflationView.swift
//  Riverhead NY Budget App
//
//  Has Town pay kept up with prices? The website's /pay-and-inflation/ as a
//  native screen: the answer, which jobs lost most and when, whether the Town is
//  saving money by it, the raises proposed for 2027, and every salary to look up,
//  by the job, by the person or by the 2027 raise, with its hourly rate.
//  PayAndInflation.swift has the data and the arithmetic, and PayScaleView.swift
//  every step of the pay scales.
//

import Charts
import SwiftUI

struct PayAndInflationView: View {
    enum Compare: String, CaseIterable, Identifiable {
        case job = "The job", person = "The person", next = "2027 raises"
        var id: String { rawValue }
    }

    enum Show: String, CaseIterable, Identifiable {
        case all = "All", less = "Less", even = "Even", more = "More"
        var id: String { rawValue }

        var side: PayAndInflation.Side? {
            switch self {
            case .all: nil
            case .less: .less
            case .even: .even
            case .more: .more
            }
        }
    }

    private let data = PayAndInflation.bundled
    @State private var query = ""
    @State private var compare = Compare.job
    @State private var show = Show.all
    @State private var kind: PayAndInflation.Kind?

    var body: some View {
        List {
            if let data {
                if query.trimmingCharacters(in: .whitespaces).isEmpty {
                    answerSection(data)
                    barsSection(data)
                    whenSection(data)
                    savingSection(data)
                    peopleSection(data)
                    comingSection(data)
                    nextSection(data)
                    stepsSection(data)
                }
                lookupSection(data)
                if query.trimmingCharacters(in: .whitespaces).isEmpty {
                    wageFloorSection(data)
                    neighborsSection
                    methodSection(data)
                }
            } else {
                ContentUnavailableView("Pay and inflation isn’t in this build",
                                       systemImage: "chart.line.downtrend.xyaxis",
                                       description: Text("One of the app’s two data files is missing. The next data sync adds it."))
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Pay and Inflation")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, prompt: "Find a job or a name")
    }

    // MARK: The answer

    private func answerSection(_ data: PayAndInflation) -> some View {
        Section {
            VStack(alignment: .leading, spacing: 10) {
                Text("Has Town pay kept up with prices?")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                paragraph("**The jobs: mostly not.** Prices in the New York area are up \(percent(data.worth(data.start) - 1)) since \(plain(data.start)). Of the \(data.jobs.count) jobs that can be compared, \(data.jobs.less) pay less than they did once inflation is counted. Another \(data.jobs.even) are about even and \(data.jobs.more) pay more.")
                paragraph("**The people: mostly yes.** Of \(data.people.count) people, \(data.people.more) can buy more than they could with their first salary on file, mostly because they moved up steps or were promoted.")
                paragraph("**The Town: a saving on each job, but not on the total.** Pay that had kept up would cost about \(millions(data.all.saved)) more a year. But the Town’s list has grown by \(data.listNow.salaries - data.listThen.salaries) salaries, so the whole list costs \(millions(data.listNow.pay - data.listThen.pay)) a year more than in \(plain(data.start)), after inflation.")
            }
            .padding(.vertical, 4)
        } footer: {
            Text("Yearly base pay, without overtime or longevity. “About even” means within 2% of keeping up with prices. This is the app’s own analysis of the Town’s records.")
        }
    }

    // MARK: Which jobs

    private func barsSection(_ data: PayAndInflation) -> some View {
        let least = min(data.bars.map(\.change).min() ?? 0, 0), most = max(data.bars.map(\.change).max() ?? 0, 0)
        let span = max(most - least, 0.01)
        return Section {
            ForEach(data.bars) { bar in
                VStack(alignment: .leading, spacing: 5) {
                    HStack(alignment: .firstTextBaseline) {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(bar.label).font(.subheadline)
                            if let note = bar.note {
                                Text(note).font(.caption).foregroundStyle(.muted)
                            }
                        }
                        Spacer()
                        Text(signed(bar.change)).font(.subheadline.weight(.bold)).monospacedDigit()
                    }
                    GeometryReader { space in
                        let zero = space.size.width * (-least / span)
                        let width = max(space.size.width * abs(bar.change) / span, 2)
                        RoundedRectangle(cornerRadius: 3)
                            .fill(bar.change < 0 ? RiverheadTheme.brandCoral : .inkGreen)
                            .frame(width: width)
                            .offset(x: bar.change < 0 ? zero - width : zero)
                    }
                    .frame(height: 8)
                    .accessibilityHidden(true)
                }
                .padding(.vertical, 2)
                .accessibilityElement(children: .combine)
            }
        } header: {
            Label("Elected offices lost the most", systemImage: "chart.bar.xaxis")
        } footer: {
            Text("How much more or less each job’s \(plain(data.now)) pay buys than its \(plain(data.start)) pay did. \(data.supervisor.text) Managers’ pay is set one person at a time, so it varies widely.")
        }
    }

    // MARK: When

    private func whenSection(_ data: PayAndInflation) -> some View {
        Section {
            if let rise = data.priceRise(2022) {
                Text("Prices in 2022 were \(percent(rise, 1)) higher than the year before. Civilian pay rose 0.25% that year and police pay 2%. The 2023 contracts won some of it back: 5% plus $1,500 for civilian staff and 6% for police.")
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Chart {
                RuleMark(y: .value("Keeping up", 100))
                    .foregroundStyle(.muted)
                    .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                    .annotation(position: .top, alignment: .trailing) {
                        Text("Keeping up with prices").font(.caption2).foregroundStyle(.muted)
                    }
                ForEach(data.levels) { point in
                    LineMark(x: .value("Year", plain(point.year)), y: .value("Buying power", point.level))
                        .foregroundStyle(by: .value("Job", point.series))
                        .symbol(by: .value("Job", point.series))
                }
            }
            .chartYScale(domain: 75...105)
            .chartForegroundStyleScale(range: [RiverheadTheme.brandBlue, RiverheadTheme.brandGold, RiverheadTheme.brandTeal, RiverheadTheme.brandCoral])
            .frame(height: 240)
            .padding(.vertical, 4)
            .accessibilityLabel("What four jobs’ pay buys each year since \(plain(data.start)), with \(plain(data.start)) as 100")
        } header: {
            Label("Most of it was lost in 2021 and 2022", systemImage: "chart.line.downtrend.xyaxis")
        } footer: {
            Text("\(plain(data.start)) is 100. Below 100, the pay buys less than it did.")
        }
    }

    // MARK: The Town's side

    private func savingSection(_ data: PayAndInflation) -> some View {
        Section {
            row("These \(data.all.jobs) jobs, had pay kept up", millions(data.all.then))
            row("What they cost in \(plain(data.now))", millions(data.all.now))
            row("Less each year", millions(data.all.saved, 2), strong: true)
            row("The whole list in \(plain(data.start)), \(data.listThen.salaries) salaries", millions(data.listThen.pay))
            row("The whole list in \(plain(data.now)), \(data.listNow.salaries) salaries", millions(data.listNow.pay))
            row("More each year", millions(data.listNow.pay - data.listThen.pay, 2), strong: true)
        } header: {
            Label("Is the Town saving money?", systemImage: "building.columns.fill")
        } footer: {
            Text("In today’s dollars. On each job, yes. On the total, no, because the list has grown. This is base pay only: overtime, health insurance and pensions come on top. When pay falls behind prices it can get harder to hire people and keep them, which these lists can’t show.")
        }
    }

    // MARK: The people

    private func peopleSection(_ data: PayAndInflation) -> some View {
        Section {
            paragraph("A contract’s raise lifts every step. A person can also climb. Most civilian staff move up half a step each January, and a police officer climbs from the Academy rate to the top step over six years.")
            paragraph("**\(data.moved.count) people changed step, rank or job.** Half of them buy at least \(percent(data.moved.median)) more than they did in \(plain(data.start)).")
            paragraph("**\(data.stayed.count) people stayed where they were.** Half of them buy at least \(percent(data.stayed.median)) less.")
        } header: {
            Label("Why most people are ahead when their jobs aren’t", systemImage: "figure.stairs")
        } footer: {
            Text("The people who are on both the \(plain(data.start)) and the \(plain(data.now)) list.")
        }
    }

    // MARK: The next contracts

    private func nextSection(_ data: PayAndInflation) -> some View {
        Section {
            paragraph("Civilian staff get 2.5% plus $1,000 in 2027, 3% plus $500 in 2028 and 3.5% in 2029. Police get 3.75% a year from 2027 to 2030, plus $500 in 2027. That keeps up only if prices rise less than about \(percent(data.civilianBreakEven, 1)) a year for civilian staff and \(percent(Self.policeBreakEven, 1)) for police.")
        } header: {
            Label("What is agreed next", systemImage: "signature")
        }
    }

    /// The yearly rise in prices that would leave a top-step officer's agreed pay buying what it buys in 2026.
    static let policeBreakEven = pow(177_716.80 / 152_900.66, 1.0 / 4) - 1

    // MARK: The draft 2027 lists

    // Worded to stay true after the vote: it says whose lists these are and points to the website for how the Board voted.
    private func comingSection(_ data: PayAndInflation) -> some View {
        let next = data.next
        return Section {
            paragraph("**Most jobs would get a little less than prices rose.** Prices in \(plain(data.now)) were \(percent(next.rise, 1)) higher than the year before. The draft lists raise civilian pay \(percent(next.terms.percent / 100, 1)) plus \(money(next.terms.flat)), police pay 3.75% plus $500 and most managers’ \(percent(next.managers, 1)). Elected offices get no raise.")
            paragraph("**Most people would get more than their job does,** because they also move up a step. Of the \(next.both) people on both lists, \(next.keepUp) would get at least \(percent(next.rise, 1)), \(next.less) would get less and \(next.none) would get nothing.")
            paragraph("**\(next.extraPeople) people would get a separate raise on top,** about \(four(next.extraCost)) a year in all. In all, \(next.salaries) salaries would come to \(millions(next.pay)), \(percent(next.change, 1)) more than in \(plain(data.now)).")
            if let url = URL(string: "https://rike4545.github.io/Riverhead-NY-Budget-Web-App/pay-and-inflation/#next-year") {
                Link(destination: url) {
                    Label("See how the Board voted, on the website", systemImage: "safari").font(.subheadline.weight(.semibold))
                }
            }
        } header: {
            Label("The raises proposed for \(plain(next.year))", systemImage: "calendar.badge.clock")
        } footer: {
            Text("From the draft salary lists the Town published on December 30, 2026, for the Board’s \(next.meeting) meeting. A final list could differ.")
        }
    }

    // MARK: Every step

    private func stepsSection(_ data: PayAndInflation) -> some View {
        Section {
            NavigationLink {
                PayScaleView(data: data)
            } label: {
                Label("See every step, by the year and by the hour", systemImage: "stairs").font(.subheadline.weight(.semibold))
            }
        } header: {
            Label("The pay scales", systemImage: "list.number")
        } footer: {
            Text("Civilian staff are on one of four pay scales with 33 steps, and police have their own. Elected offices and managers have no steps.")
        }
    }

    // MARK: Every salary

    private func lookupSection(_ data: PayAndInflation) -> some View {
        let from = switch compare { case .job: data.jobLines; case .person: data.personLines; case .next: data.nextLines }
        let rows = PayAndInflation.lines(from, matching: query, kind: kind, side: compare == .next ? nil : show.side)
        return Section {
            Picker("What to compare", selection: $compare) {
                ForEach(Compare.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)
            Picker("Which jobs", selection: $kind) {
                Text("All of them").tag(PayAndInflation.Kind?.none)
                ForEach(PayAndInflation.Kind.allCases, id: \.self) { Text($0.title).tag(PayAndInflation.Kind?.some($0)) }
            }
            if compare != .next {
                Picker("What the pay buys", selection: $show) {
                    ForEach(Show.allCases) { Text($0.rawValue).tag($0) }
                }
            }
            if rows.isEmpty {
                Text("Nothing matches.").font(.subheadline).foregroundStyle(.muted)
            }
            ForEach(rows) { line in
                NavigationLink {
                    PayAndInflationLineView(line: line, compare: compare, data: data)
                } label: {
                    HStack {
                        VStack(alignment: .leading, spacing: 1) {
                            Text(compare == .job ? line.title : line.people[0]).font(.subheadline.weight(.semibold))
                            Text(compare == .job ? jobDetail(line) : line.title).font(.caption).foregroundStyle(.muted)
                        }
                        Spacer()
                        Text(line.change.map(signed) ?? "—")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(line.change.map { compare == .next ? raiseColor($0, data.next.rise) : sideColor($0) } ?? .muted)
                            .monospacedDigit()
                            .accessibilityLabel(line.change.map { compare == .next ? raiseInWords($0, data.next.rise) : spoken($0) } ?? "Not compared")
                    }
                }
            }
        } header: {
            Label("Look up a salary", systemImage: "magnifyingglass")
        } footer: {
            switch compare {
            case .job: Text("What the same step, rank, office or title paid in \(plain(data.start)), whoever held it. People paid the same for the same step share a line.")
            case .person: Text("What each person earned the first time they were on the list, from \(plain(data.start)) on. Moving up a step or being promoted counts here.")
            case .next: Text("What the draft lists for \(data.next.meeting) would pay each person, beside their \(plain(data.now)) pay. A step up, a promotion or a separate raise counts here. Green is at least the \(percent(data.next.rise, 1)) prices rose in \(plain(data.now)).")
            }
        }
    }

    private func jobDetail(_ line: PayAndInflation.Line) -> String {
        [line.step, line.people.count == 1 ? line.people[0] : "\(line.people.count) people"].compactMap { $0 }.joined(separator: " · ")
    }

    // MARK: The wage floor

    private func wageFloorSection(_ data: PayAndInflation) -> some View {
        let minimum = PayAndInflation.minimumWage
        let paid = data.personLines.filter { $0.week != nil }.sorted { rate($0, data) < rate($1, data) }
        let below = paid.filter { rate($0, data) < minimum }.count
        return Section {
            Text("New York’s minimum wage on Long Island is \(cents(minimum)) an hour in 2026, and stays there on January 1, 2027. The lowest hourly rate behind a salary on the Town’s list is \(perHour(data.hourlyRange.lowerBound)). \(below == 0 ? "None is below the minimum." : "\(below) are below the minimum.")")
                .font(.subheadline)
                .fixedSize(horizontal: false, vertical: true)
            ForEach(Array(paid.prefix(10))) { line in
                HStack {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(line.people[0]).font(.subheadline.weight(.semibold))
                        Text(line.title).font(.caption).foregroundStyle(.muted)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 1) {
                        Text("\(perHour(rate(line, data))) an hour").font(.subheadline.weight(.bold)).monospacedDigit()
                        Text("\(money(line.pay)) a year").font(.caption).foregroundStyle(.muted).monospacedDigit()
                    }
                }
                .accessibilityElement(children: .combine)
            }
        } header: {
            Label("The wage floor", systemImage: "dollarsign.circle")
        } footer: {
            Text("The ten lowest hourly rates in \(plain(data.now)). Minimum wage: New York State Department of Labor, dol.ny.gov/minimum-wage-0.")
        }
    }

    private var neighborsSection: some View {
        Section {
            NavigationLink {
                PeerTitlePayView()
            } label: {
                Label("Compare the same job in Southampton and Southold", systemImage: "building.2")
                    .font(.subheadline.weight(.semibold))
            }
        }
    }

    // MARK: Method

    private func methodSection(_ data: PayAndInflation) -> some View {
        Section {
            paragraph("**Why \(plain(data.start)).** It is the first year on file when every union’s pay was settled. The January 2018 list still had police at 2015 pay: their contract had run out, and the next one wasn’t approved until October 2018. Starting there would make police pay look level with prices.")
            paragraph("**Civilian staff.** Each salary was carried back through the yearly raises to what the same step paid in \(plain(data.start)).")
            paragraph("**Police.** The same step or rank on each list. The \(plain(data.now)) salaries include the $2,550 for wearing body cameras that is now part of an officer’s base pay ($2,620 for sergeants and lieutenants).")
            paragraph("**Elected offices and managers.** The same office or title. A manager’s title is compared only if one person held it in \(plain(data.start)).")
            paragraph("**Pay by the hour.** A year’s base pay over the hours in a work year: 1,827 on a 35-hour week and 2,088 on a 40-hour one, to four decimals, as the Town prints a rate. Town payroll says which week each person is on. \(data.hourlyCount) salaries have an hourly rate. Elected offices, the police chief and captain, and three managers have no set hours on record. An officer’s contract schedules fewer days than a 40-hour week would, so an hour on duty pays more.")
            paragraph("**Steps.** Every civilian salary on the \(plain(data.now)) list is a step printed in the contract approved on December 16, 2025 (Resolution 2025-1001), to within 5 cents.")
            paragraph("**Prices.** The U.S. Bureau of Labor Statistics’ Consumer Price Index for the New York area. The figure for \(plain(data.now)) covers \(data.pricesCover).")
            DisclosureGroup("The contracts behind the raises") {
                ForEach(data.contracts) { contract in
                    VStack(alignment: .leading, spacing: 3) {
                        Text("\(contract.union), \(contract.years)").font(.subheadline.weight(.semibold))
                        Text(contract.did).font(.subheadline)
                        Text("Resolution \(contract.resolution), packet page \(plain(contract.page))").font(.caption).foregroundStyle(.muted)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityElement(children: .combine)
                }
            }
            .font(.subheadline.weight(.semibold))
        } header: {
            Label("How this was worked out", systemImage: "function")
        }
    }

    private func paragraph(_ text: LocalizedStringKey) -> some View {
        Text(text).font(.subheadline).fixedSize(horizontal: false, vertical: true)
    }
}

// MARK: - One job or person

struct PayAndInflationLineView: View {
    let line: PayAndInflation.Line
    let compare: PayAndInflationView.Compare
    let data: PayAndInflation

    private var under: String? {
        compare == .job ? line.step : [line.title, line.step].compactMap { $0 }.joined(separator: " · ")
    }

    var body: some View {
        List {
            Section {
                VStack(alignment: .leading, spacing: 4) {
                    Text(compare == .job ? line.title : line.people[0]).font(.title3.weight(.bold))
                    if let under {
                        Text(under).font(.subheadline).foregroundStyle(.muted)
                    }
                }
                .padding(.vertical, 2)
                if compare == .next {
                    if let was = line.was { row("Paid in \(plain(data.now))", money(was)) }
                    row("Proposed for \(plain(data.next.year))", money(line.pay))
                    byTheHour
                    if let change = line.change, let was = line.was {
                        row("Raise", raiseInWords(change, data.next.rise), strong: true)
                        row("A year", money(line.pay - was))
                    }
                } else if let then = line.then, let was = line.was, let year = line.year, let change = line.change {
                    row(compare == .person ? "First salary on file, \(plain(year))" : "Paid in \(plain(year))", money(then))
                    row("In \(plain(data.now)) dollars", four(was))
                    row("Pays in \(plain(data.now))", money(line.pay))
                    byTheHour
                    row("What it buys", spoken(change), strong: true)
                } else {
                    row("Pays in \(plain(data.now))", money(line.pay))
                    byTheHour
                }
            } footer: {
                if let note = line.note { Text(note) }
            }

            if compare == .person, line.own.count > 1 {
                Section("This salary against prices") {
                    Chart {
                        ForEach(line.own) { point in
                            LineMark(x: .value("Year", plain(point.year)), y: .value("Dollars", point.pay))
                                .foregroundStyle(by: .value("Line", "Salary"))
                            LineMark(x: .value("Year", plain(point.year)), y: .value("Dollars", point.kept))
                                .foregroundStyle(by: .value("Line", "First salary, raised with prices"))
                                .lineStyle(StrokeStyle(lineWidth: 2, dash: [4, 3]))
                        }
                    }
                    .frame(height: 200)
                    .accessibilityLabel("Salary each year against the first salary raised with prices")
                    ForEach(line.own) { point in
                        HStack {
                            Text(plain(point.year)).font(.subheadline.weight(.semibold))
                            Spacer()
                            Text(money(point.pay)).font(.subheadline).monospacedDigit()
                            Text("against \(four(point.kept))").font(.caption).foregroundStyle(.muted).monospacedDigit()
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }

            if compare == .job, line.people.count > 1 {
                Section("\(line.people.count) people on this line") {
                    ForEach(line.people, id: \.self) { Text($0).font(.subheadline) }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Pay and Inflation")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// The hourly rate behind the salary, for a job with set hours.
    @ViewBuilder private var byTheHour: some View {
        if let week = line.week, let rate = data.hourly(line.pay, week) {
            row("By the hour, on a \(week)-hour week", perHour(rate))
        }
    }
}

// MARK: - Shared pieces

private func row(_ label: String, _ value: String, strong: Bool = false) -> some View {
    HStack(alignment: .firstTextBaseline) {
        Text(label).font(.subheadline.weight(strong ? .semibold : .regular))
        Spacer()
        Text(value).font(.subheadline.weight(strong ? .bold : .semibold)).monospacedDigit().multilineTextAlignment(.trailing)
    }
    .accessibilityElement(children: .combine)
}

/// A year or a page number, without a thousands separator.
private func plain(_ n: Int) -> String { String(n) }

private func money(_ v: Double) -> String {
    v.formatted(.currency(code: "USD").precision(.fractionLength(0)))
}

private func cents(_ v: Double) -> String {
    v.formatted(.currency(code: "USD").precision(.fractionLength(2)))
}

/// An hourly rate, to four decimals: "$31.0611", as the Town prints one. PayScaleView uses it too.
func perHour(_ v: Double) -> String {
    v.formatted(.currency(code: "USD").precision(.fractionLength(4)))
}

/// An amount in today's dollars, to four figures: the price index has no more to give.
private func four(_ v: Double) -> String {
    v.formatted(.currency(code: "USD").precision(.significantDigits(4)))
}

private func millions(_ v: Double, _ places: Int = 1) -> String {
    "$\((v / 1_000_000).formatted(.number.precision(.fractionLength(places)))) million"
}

private func percent(_ share: Double, _ places: Int = 0) -> String {
    "\((abs(share) * 100).formatted(.number.precision(.fractionLength(places))))%"
}

private func signed(_ share: Double) -> String {
    (share < 0 ? "−" : "+") + percent(share, 1)
}

private func spoken(_ share: Double) -> String {
    let amount = "\(percent(share, 1)) \(share < 0 ? "less" : "more")"
    return PayAndInflation.side(share) == .even ? "About even, \(amount)" : amount
}

/// A salary's hourly rate, for putting salaries with set hours in order.
private func rate(_ line: PayAndInflation.Line, _ data: PayAndInflation) -> Double {
    data.hourly(line.pay, line.week) ?? 0
}

/// A 2027 raise beside the rise in prices: "5.4%, more than prices rose".
private func raiseInWords(_ share: Double, _ rise: Double) -> String {
    abs(share) < 0.0005 ? "None" : "\(percent(share, 1)), \(share >= rise ? "more" : "less") than prices rose"
}

private func raiseColor(_ share: Double, _ rise: Double) -> Color {
    share >= rise ? .inkGreen : RiverheadTheme.brandCoral
}

/// Not called `tint`: inside a view that name is SwiftUI's own modifier.
private func sideColor(_ share: Double) -> Color {
    switch PayAndInflation.side(share) {
    case .less: RiverheadTheme.brandCoral
    case .even: .muted
    case .more: .inkGreen
    }
}
