//
//  PayAndInflation.swift
//  Riverhead NY Budget App
//
//  Has Town pay kept up with prices? The data and the arithmetic behind
//  PayAndInflationView, the app's copy of the website's /pay-and-inflation/.
//
//  Three bundled files, all the website's: pay-and-inflation.json (what every
//  salary on the January 2026 list pays, what the same job paid in 2019, each
//  person's first salary since 2009 and a few jobs' pay every year since then,
//  all before inflation, with the draft 2027 lists, the hours in each person's
//  week and the civilian contract's steps), price-index.json (the New York-area
//  Consumer Price Index by year) and private-pay.json (raises for the same jobs
//  at private companies in the New York area). The arithmetic is the same as the
//  website's lib/pay-and-inflation.ts: an earlier year's pay times the rise in
//  prices, or in private pay, since; and a yearly salary over the hours in a work
//  year. Nothing worked out here is typed in.
//

import Foundation

// MARK: - The three files

struct PayAndInflationDocument: Decodable, Sendable {
    struct First: Decodable, Sendable {
        let year: Int
        let pay: Double
        /// Still at the same step, rank or title as in that year.
        let same: Bool
    }

    struct Began: Decodable, Sendable {
        let year: Int
        let pay: Double
        let title: String
    }

    struct Salary: Decodable, Sendable {
        let name: String
        let title: String
        let step: String?
        let kind: PayAndInflation.Kind
        let pay: Double
        /// The civilian pay scale the salary is on.
        let scale: String?
        /// Hours a week the salary is for, by payroll's record. Nil for a job with no set hours.
        let week: Int?
        /// What the same step, rank, office or title paid in 2019, and would pay on the draft 2027 list.
        let then: Double?
        let next: Double?
        let note: String?
        /// The person's own first salary from 2019 on, and their first since 2009. Nil for someone new in 2026.
        let first: First?
        let began: Began?
        /// The person's own salary on each January list from 2019 on, by year.
        let own: [String: Double]
    }

    struct Contract: Decodable, Identifiable, Sendable {
        let union: String
        let years: String
        let resolution: String
        let approved: String
        let page: Int
        let words: String
        let did: String

        var id: String { resolution }
    }

    struct Series: Decodable, Sendable {
        let id: String
        let pay: [String: Double]
    }

    /// A few jobs' pay on every January list since the first one on file.
    struct Long: Decodable, Sendable {
        let first: Int
        let series: [Series]
    }

    struct ListYear: Decodable, Sendable {
        let year: Int
        let salaries: Int
        let pay: Double
    }

    struct Office: Decodable, Sendable {
        let office: Double
        let text: String
    }

    /// One salary on the draft 2027 lists.
    struct Coming: Decodable, Sendable {
        let name: String
        let title: String
        let step: String?
        let kind: PayAndInflation.Kind
        let week: Int?
        /// The person's 2026 salary, if they were on that list.
        let was: Double?
        let list: Double
        /// The pay with a separate raise from the same agenda, for someone who would get one.
        let raised: Double?

        var pay: Double { raised ?? list }
    }

    struct Next: Decodable, Sendable {
        struct Terms: Decodable, Sendable {
            let percent: Double
            let flat: Double
        }

        let year: Int
        /// The day the Board votes, "2027-01-05".
        let meeting: String
        let civilian: Terms
        let salaries: [Coming]
    }

    /// The civilian contract's pay scales: a group's starting pay in the first year, and what each half step adds.
    struct Scales: Decodable, Sendable {
        struct Term: Decodable, Sendable {
            let year: Int
            let percent: Double
            let flat: Double
        }

        struct Group: Decodable, Sendable {
            let group: String
            let start: Double
            let half: Double
            /// One group's steps start again from step 11A.
            let from11A: Double?
        }

        struct Schedule: Decodable, Sendable {
            let id: String
            let name: String
            let week: Int
            let groups: [Group]
        }

        let years: [Int]
        let terms: [Term]
        let steps: [String]
        let schedules: [Schedule]
    }

    let start: Int
    let now: Int
    let contracts: [Contract]
    let supervisor: Office
    let long: Long
    let lists: [ListYear]
    /// Hours in a work year of 261 days, by the hours in the week.
    let hours: [String: Double]
    let scale: Scales
    let next: Next
    let salaries: [Salary]
}

struct PriceIndexDocument: Decodable, Sendable {
    struct Year: Decodable, Sendable {
        let index: Double
        /// The last month the year's average covers.
        let through: Int
    }

    let years: [String: Year]
}

/// The Employment Cost Index for private companies in the New York area: how much pay for the same jobs rose over 12 months, in
/// percent, four times a year.
struct PrivatePayDocument: Decodable, Sendable {
    /// "March", "June", "September", "December".
    let quarters: [String]
    let years: [String: [Double]]
}

// MARK: - What they say together

struct PayAndInflation: Sendable {
    enum Kind: String, Decodable, CaseIterable, Sendable {
        case civilian, police, elected, manager

        var title: String {
            switch self {
            case .civilian: "Civilian staff"
            case .police: "Police"
            case .elected: "Elected offices"
            case .manager: "Managers"
            }
        }
    }

    enum Side: Sendable {
        case less, even, more
    }

    /// One row: a job, or a person. `was` is the earlier pay in today's dollars, and `like` that pay with private companies' raises since.
    struct Line: Identifiable, Sendable {
        let id: String
        let title: String
        let step: String?
        let kind: Kind
        var people: [String]
        let pay: Double
        /// Hours a week, for the hourly rate. Nil for a job with no set hours.
        let week: Int?
        let then: Double?
        let year: Int?
        let was: Double?
        let like: Double?
        /// How much more or less the pay buys, as a share: -0.05 is 5% less.
        let change: Double?
        let note: String?
        /// The person's first job on a list, where it was another one.
        let startedAs: String?
        let own: [YearPay]
    }

    struct YearPay: Identifiable, Sendable {
        let year: Int
        let pay: Double
        /// The first year's pay, had it risen with prices.
        let kept: Double
        var id: Int { year }
    }

    struct Tally: Sendable {
        let count: Int
        let less: Int
        let even: Int
        let more: Int
        let median: Double
    }

    struct Bar: Identifiable, Sendable {
        let label: String
        let note: String?
        let change: Double
        var id: String { label }
    }

    struct Together: Sendable {
        let jobs: Int
        /// The 2019 pay of these jobs, in today's dollars, and what they pay now.
        let then: Double
        let now: Double
        var saved: Double { then - now }
        var change: Double { now / then - 1 }
    }

    /// How much something has gone up since `start` and since the first list, as shares.
    struct Growth: Identifiable, Sendable {
        let id: String
        let label: String
        /// Prices and private companies' raises, which the Town's jobs are set beside.
        let yardstick: Bool
        let recent: Double
        let long: Double
    }

    /// One year of the chart: how much a job's pay, prices or private pay had gone up since the first list, in percent.
    struct LinePoint: Identifiable, Sendable {
        let series: String
        let year: Int
        let percent: Double
        var id: String { "\(series) \(year)" }
    }

    /// People by the year they were first on a list with a yearly salary.
    struct Cohort: Identifiable, Sendable {
        let label: String
        let count: Int
        /// Can buy more now than with that salary, and got more than private companies' raises.
        let more: Int
        let beatPrivate: Int
        let median: Double
        var id: String { label }
    }

    /// The draft 2027 lists, set against the latest year's rise in prices.
    struct Coming: Sendable {
        let year: Int
        /// "January 5, 2027".
        let meeting: String
        let terms: PayAndInflationDocument.Next.Terms
        /// The usual raise for a manager's job.
        let managers: Double
        let rise: Double
        /// People on both lists: at least the rise in prices, less than it, and nothing.
        let both: Int
        let keepUp: Int
        let less: Int
        let none: Int
        let median: Double
        /// People with a separate raise, and what those raises come to in a year.
        let extraPeople: Int
        let extraCost: Double
        let salaries: Int
        let pay: Double
        /// The whole list against 2026's.
        let change: Double
    }

    /// One step of a pay scale: its pay in each year, and how many people are on it in 2026.
    struct Rung: Identifiable, Sendable {
        let step: String
        let pay: [Double]
        let people: Int
        var id: String { step }
    }

    struct Ladder: Identifiable, Sendable {
        let id: String
        let name: String
        let titles: [String]
        let rungs: [Rung]
    }

    struct Scale: Identifiable, Sendable {
        let id: String
        let name: String
        let week: Int
        let years: [Int]
        let ladders: [Ladder]
    }

    /// Within 2% of keeping up with prices counts as about even.
    static let even = 0.02
    /// New York's minimum wage for Long Island in 2026 (dol.ny.gov/minimum-wage-0).
    static let minimumWage = 17.0

    private static let months = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]

    static func side(_ change: Double) -> Side {
        change < -even ? .less : change > even ? .more : .even
    }

    static let bundled = PayAndInflation(
        pay: Bundle.main.url(forResource: "pay-and-inflation", withExtension: "json"),
        prices: Bundle.main.url(forResource: "price-index", withExtension: "json"),
        companies: Bundle.main.url(forResource: "private-pay", withExtension: "json")
    )

    /// The job-by-job comparison starts here, 2019, and the first list on file is from `since`, 2009.
    let start: Int
    let since: Int
    let now: Int
    let contracts: [PayAndInflationDocument.Contract]
    let supervisor: PayAndInflationDocument.Office
    let jobLines: [Line]
    let personLines: [Line]
    /// Everyone on the draft 2027 lists beside their 2026 pay, with no inflation in it.
    let nextLines: [Line]
    let next: Coming
    let scales: [Scale]
    /// The middle civilian salary, and the yearly rise in prices that would leave its agreed raises buying what it buys now.
    let middleCivilian: Double
    let civilianBreakEven: Double
    let jobs: Tally
    let people: Tally
    /// How many of today's staff were on a list before `start`, and everyone by when they were first on one.
    let before: Int
    let cohorts: [Cohort]
    let moved: Tally
    let stayed: Tally
    let all: Together
    /// What the same jobs would cost now over what they do, had their pay grown as private companies' did.
    let privateCost: Double
    let byKind: [Kind: Together]
    let bars: [Bar]
    /// The two yardsticks, then five Town jobs.
    let growth: [Growth]
    let rises: [LinePoint]
    /// The whole January list in 2019, in today's dollars, and now.
    let listThen: (salaries: Int, pay: Double)
    let listNow: (salaries: Int, pay: Double)
    /// "January to November" while the year isn't over, or "the whole year".
    let pricesCover: String
    /// "September 2026", the latest quarter of private pay.
    let privateThrough: String
    /// Hours in a work year, by the hours in the week.
    let hours: [Int: Double]
    /// How many of the 2026 salaries have an hourly rate, and the lowest and highest.
    let hourlyCount: Int
    let hourlyRange: ClosedRange<Double>
    private let index: [Int: Double]

    /// Nil when a file is missing, doesn't decode, or has no prices for a year the pay needs.
    init?(pay: URL?, prices: URL?, companies: URL?) {
        guard let pay, let prices, let companies,
              let payData = try? Data(contentsOf: pay), let priceData = try? Data(contentsOf: prices), let privateData = try? Data(contentsOf: companies),
              let doc = try? JSONDecoder().decode(PayAndInflationDocument.self, from: payData),
              let priceDoc = try? JSONDecoder().decode(PriceIndexDocument.self, from: priceData),
              let privateDoc = try? JSONDecoder().decode(PrivatePayDocument.self, from: privateData)
        else { return nil }
        self.init(doc, priceDoc, privateDoc)
    }

    init?(_ doc: PayAndInflationDocument, _ prices: PriceIndexDocument, _ companies: PrivatePayDocument) {
        let years = doc.long.first...doc.now
        var index: [Int: Double] = [:]
        for year in years {
            guard let y = prices.years[String(year)], y.index > 0 else { return nil }
            index[year] = y.index
        }
        let latest = index[doc.now]!
        func worth(_ year: Int) -> Double { latest / (index[year] ?? latest) }
        func change(_ pay: Double, _ was: Double, _ year: Int) -> Double { pay / (was * worth(year)) - 1 }

        // The Bureau gives a local area's change over 12 months, four times a year, so each quarter is followed from year to year
        // by itself, and the quarters published for the latest year are averaged.
        guard let newest = companies.years[String(doc.now)], !newest.isEmpty, newest.count <= companies.quarters.count,
              years.allSatisfy({ (companies.years[String($0)]?.count ?? 0) >= newest.count }) else { return nil }
        var privateGrowth: [Int: Double] = [:]
        for year in years {
            let quarters = newest.indices.map { q in
                stride(from: year + 1, through: doc.now, by: 1).reduce(1.0) { $0 * (1 + companies.years[String($1)]![q] / 100) }
            }
            privateGrowth[year] = quarters.reduce(0, +) / Double(quarters.count)
        }
        /// How many times over private companies' pay for the same jobs has grown since a year.
        func like(_ year: Int) -> Double { privateGrowth[year] ?? 1 }
        privateThrough = "\(companies.quarters[newest.count - 1]) \(doc.now)"

        start = doc.start
        since = doc.long.first
        now = doc.now
        contracts = doc.contracts
        supervisor = doc.supervisor
        self.index = index
        let hours = Dictionary(uniqueKeysWithValues: doc.hours.compactMap { week, year in Int(week).map { ($0, year) } })
        self.hours = hours
        let rates = doc.salaries.compactMap { s in s.week.flatMap { hours[$0] }.map { s.pay / $0 } }
        guard let lowest = rates.min(), let highest = rates.max(), let rise = index[doc.now - 1].map({ latest / $0 - 1 }) else { return nil }
        hourlyCount = rates.count
        hourlyRange = lowest...highest
        let through = prices.years[String(doc.now)]!.through
        pricesCover = through == 12 ? "the whole year" : "January to \(Self.months[max(through, 1) - 1])"

        // Everyone paid the same for the same step, rank or office is one line. People each have their own.
        var order: [String] = []
        var lines: [String: Line] = [:]
        for s in doc.salaries {
            let key = "\(s.title)|\(s.step ?? "")|\(s.pay)|\(s.then ?? 0)"
            if lines[key] != nil {
                lines[key]!.people.append(s.name)
            } else {
                order.append(key)
                lines[key] = Line(id: key, title: s.title, step: s.step, kind: s.kind, people: [s.name], pay: s.pay, week: s.week,
                                  then: s.then, year: s.then == nil ? nil : doc.start, was: s.then.map { $0 * worth(doc.start) },
                                  like: s.then.map { $0 * like(doc.start) },
                                  change: s.then.map { change(s.pay, $0, doc.start) }, note: s.note, startedAs: nil, own: [])
            }
        }
        jobLines = order.compactMap { lines[$0] }
        personLines = doc.salaries.map { s in
            // Their first salary on file, then each list from 2019 on. The file leaves out the years between.
            let own: [YearPay] = s.began.map { began in
                ([(began.year, began.pay)] + s.own.compactMap { year, pay in Int(year).map { ($0, pay) } }.filter { $0.0 > began.year }.sorted { $0.0 < $1.0 })
                    .map { YearPay(year: $0.0, pay: $0.1, kept: began.pay * worth(began.year) / worth($0.0)) }
            } ?? []
            return Line(id: "\(s.name)|\(s.title)", title: s.title, step: s.step, kind: s.kind, people: [s.name], pay: s.pay, week: s.week,
                        then: s.began?.pay, year: s.began?.year, was: s.began.map { $0.pay * worth($0.year) }, like: s.began.map { $0.pay * like($0.year) },
                        change: s.began.map { change(s.pay, $0.pay, $0.year) },
                        note: s.began == nil ? "First on the list in \(doc.now)." : nil, startedAs: s.began.flatMap { $0.title == s.title ? nil : $0.title }, own: own)
        }

        func middle(_ values: [Double]) -> Double {
            let s = values.sorted()
            return s.isEmpty ? 0 : s.count % 2 == 1 ? s[s.count / 2] : (s[s.count / 2 - 1] + s[s.count / 2]) / 2
        }
        func tally(_ s: [Double]) -> Tally {
            Tally(count: s.count, less: s.filter { Self.side($0) == .less }.count, even: s.filter { Self.side($0) == .even }.count,
                  more: s.filter { Self.side($0) == .more }.count, median: middle(s))
        }
        let compared = doc.salaries.filter { $0.then != nil }
        jobs = tally(compared.map { change($0.pay, $0.then!, doc.start) })
        let known = doc.salaries.filter { $0.began != nil }
        people = tally(known.map { change($0.pay, $0.began!.pay, $0.began!.year) })
        before = known.filter { $0.began!.year < doc.start }.count
        let first = doc.long.first
        cohorts = [(first, first, "\(first) or before"), (first + 1, first + 5, "\(first + 1) to \(first + 5)"), (first + 6, doc.start - 1, "\(first + 6) to \(doc.start - 1)"), (doc.start, doc.now - 1, "\(doc.start) to \(doc.now - 1)")].map { from, to, label in
            let here = known.filter { (from...to).contains($0.began!.year) }
            let changes = here.map { change($0.pay, $0.began!.pay, $0.began!.year) }
            return Cohort(label: label, count: here.count, more: changes.filter { Self.side($0) == .more }.count,
                          beatPrivate: here.filter { Self.side($0.pay / ($0.began!.pay * like($0.began!.year)) - 1) == .more }.count, median: middle(changes))
        }
        let sinceStart = doc.salaries.filter { $0.first?.year == doc.start }
        moved = tally(sinceStart.filter { !$0.first!.same }.map { change($0.pay, $0.first!.pay, doc.start) })
        stayed = tally(sinceStart.filter { $0.first!.same }.map { change($0.pay, $0.first!.pay, doc.start) })

        func together(_ rows: [PayAndInflationDocument.Salary]) -> Together {
            Together(jobs: rows.count, then: rows.reduce(0) { $0 + $1.then! } * worth(doc.start), now: rows.reduce(0) { $0 + $1.pay })
        }
        all = together(compared)
        privateCost = compared.reduce(0) { $0 + $1.then! } * like(doc.start) - compared.reduce(0) { $0 + $1.pay }
        byKind = Dictionary(uniqueKeysWithValues: Kind.allCases.map { kind in (kind, together(compared.filter { $0.kind == kind })) })

        // The same bars as the website: each office and rank, the civilian scale as one, and the managers as one.
        func bar(_ label: String, _ title: String, step: String? = nil) -> Bar? {
            compared.first { $0.title == title && (step == nil || $0.step == step) }
                .map { Bar(label: label, note: nil, change: change($0.pay, $0.then!, doc.start)) }
        }
        let office = compared.first { $0.title == "Town Supervisor" }
            .map { Bar(label: "Town Supervisor", note: "The office’s full salary", change: change(doc.supervisor.office, $0.then!, doc.start)) }
        let civilian = byKind[.civilian]!, manager = byKind[.manager]!
        bars = ([
            office,
            bar("Council member", "Council member"),
            bar("Superintendent of Highways", "Superintendent of Highways"),
            bar("Town Clerk, justices and assessors", "Town Clerk"),
            bar("Receiver of Taxes", "Receiver of Taxes"),
            Bar(label: "Civilian staff", note: "\(civilian.jobs) jobs together", change: civilian.change),
            bar("Police captain", "Police Captain"),
            bar("Police officer, top step", "Police Officer", step: "Top step"),
            bar("Police officer, first year", "Police Officer", step: "1st year"),
            bar("Detective, grade I", "Detective, grade I"),
            bar("Police lieutenant", "Police Lieutenant"),
            bar("Police sergeant", "Police Sergeant"),
            bar("Chief of Police", "Chief of Police"),
            Bar(label: "Managers", note: "\(manager.jobs) jobs together", change: manager.change)
        ] as [Bar?]).compactMap { $0 }.sorted { $0.change < $1.change }

        // How much each has gone up from one year to another: the two yardsticks, then the Town's jobs.
        let pay = Dictionary(uniqueKeysWithValues: doc.long.series.map { ($0.id, $0.pay) })
        func rose(_ id: String, _ from: Int, _ to: Int) -> Double {
            switch id {
            case "prices": return worth(from) / worth(to) - 1
            case "private": return like(from) / like(to) - 1
            default:
                guard let was = pay[id]?[String(from)], let then = pay[id]?[String(to)], was > 0 else { return 0 }
                return then / was - 1
            }
        }
        let names = [("prices", "Prices"), ("private", "Raises at private companies"), ("sergeant", "Police sergeant"), ("officer", "Police officer, top step"),
                     ("civilian", "Civilian staff"), ("council", "Council member"), ("supervisor", "Town Supervisor")]
        guard names.dropFirst(2).allSatisfy({ id, _ in years.allSatisfy { pay[id]?[String($0)] != nil } }) else { return nil }
        growth = names.map { id, label in
            Growth(id: id, label: label, yardstick: id == "prices" || id == "private", recent: rose(id, doc.start, doc.now), long: rose(id, first, doc.now))
        }
        // The sergeant's line would sit on the officer's, and the Supervisor's on the council's.
        rises = names.filter { $0.0 != "sergeant" && $0.0 != "supervisor" }.flatMap { id, label in
            years.map { LinePoint(series: label, year: $0, percent: rose(id, first, $0) * 100) }
        }

        func list(_ year: Int) -> (salaries: Int, pay: Double)? {
            doc.lists.first { $0.year == year }.map { ($0.salaries, $0.pay * worth(year)) }
        }

        // The draft 2027 lists. A raise here is the change in pay itself.
        let coming = doc.next.salaries
        nextLines = coming.map { s in
            Line(id: "\(s.name)|\(s.title)|\(doc.next.year)", title: s.title, step: s.step, kind: s.kind, people: [s.name], pay: s.pay, week: s.week,
                 then: s.was, year: s.was == nil ? nil : doc.now, was: s.was, like: nil, change: s.was.map { s.pay / $0 - 1 },
                 note: s.raised.map { "Includes a separate raise of \(Self.dollars($0 - s.list))." } ?? (s.was == nil ? "Not on the \(doc.now) list." : nil), startedAs: nil, own: [])
        }
        let raises = coming.compactMap { s in s.was.map { s.pay / $0 - 1 } }
        let whole = coming.reduce(0) { $0 + $1.pay }
        next = Coming(
            year: doc.next.year, meeting: Self.longDate(doc.next.meeting), terms: doc.next.civilian,
            managers: middle(doc.salaries.filter { $0.kind == .manager }.compactMap { s in s.next.map { $0 / s.pay - 1 } }), rise: rise,
            both: raises.count, keepUp: raises.filter { $0 >= rise }.count, less: raises.filter { $0 < rise && $0 > 0 }.count, none: raises.filter { $0 <= 0 }.count,
            median: middle(raises), extraPeople: coming.filter { $0.raised != nil }.count, extraCost: whole - coming.reduce(0) { $0 + $1.list },
            salaries: coming.count, pay: whole, change: whole / doc.salaries.reduce(0) { $0 + $1.pay } - 1
        )

        // The civilian pay scales: each step's pay in the contract's first year, then each year's raise.
        func everyYear(_ first: Double) -> [Double] {
            doc.scale.terms.reduce([first]) { $0 + [$0[$0.count - 1] * (1 + $1.percent / 100) + $1.flat] }.map { ($0 * 100).rounded() / 100 }
        }
        scales = doc.scale.schedules.map { schedule in
            Scale(id: schedule.id, name: schedule.name, week: schedule.week, years: doc.scale.years, ladders: schedule.groups.map { g in
                let here = doc.salaries.filter { $0.scale == schedule.id && $0.step?.hasPrefix("Group \(g.group),") == true }
                return Ladder(id: g.group, name: "Group \(g.group)", titles: Set(here.map(\.title)).sorted(), rungs: doc.scale.steps.enumerated().map { i, step in
                    let pay = i > 16 ? g.from11A.map { $0 + Double(i - 17) * g.half } : nil
                    let called = "Group \(g.group), \(step == "P" ? "starting step" : "step \(step)")"
                    return Rung(step: step == "P" ? "Start" : step, pay: everyYear(pay ?? g.start + Double(i) * g.half), people: here.filter { $0.step == called }.count)
                })
            })
        }
        let civilians = compared.filter { $0.kind == .civilian }.map(\.pay).sorted()
        guard !civilians.isEmpty, !doc.scale.terms.isEmpty else { return nil }
        middleCivilian = civilians[civilians.count / 2]
        civilianBreakEven = pow(doc.scale.terms.reduce(middleCivilian) { $0 * (1 + $1.percent / 100) + $1.flat } / middleCivilian, 1 / Double(doc.scale.terms.count)) - 1
        guard let then = list(doc.start), let latestList = list(doc.now) else { return nil }
        listThen = then
        listNow = latestList
    }

    /// How many of today's dollars one of `year`'s comes to.
    func worth(_ year: Int) -> Double {
        (index[now] ?? 1) / (index[year] ?? index[now] ?? 1)
    }

    /// A salary by the hour: the year's pay over the hours in a work year. Nil for a job with no set hours.
    func hourly(_ pay: Double, _ week: Int?) -> Double? {
        week.flatMap { hours[$0] }.map { pay / $0 }
    }

    private static func dollars(_ v: Double) -> String {
        v.formatted(.currency(code: "USD").precision(.fractionLength(0)))
    }

    /// "January 5, 2027" from "2027-01-05".
    private static func longDate(_ iso: String) -> String {
        let parts = iso.split(separator: "-").compactMap { Int($0) }
        return parts.count == 3 && (1...12).contains(parts[1]) ? "\(months[parts[1] - 1]) \(parts[2]), \(parts[0])" : iso
    }

    /// The lines that match a search, a kind of job and a side, biggest loss first.
    static func lines(_ lines: [Line], matching query: String, kind: Kind?, side: Side?) -> [Line] {
        let words = query.lowercased().split { $0 == " " || $0 == "," }.map(String.init)
        return lines
            .filter { line in
                (kind == nil || line.kind == kind)
                    && (side == nil || line.change.map(Self.side) == side)
                    && (words.isEmpty || words.allSatisfy { "\(line.title) \(line.step ?? "")".lowercased().contains($0) }
                        || line.people.contains { name in words.allSatisfy { name.lowercased().contains($0) } })
            }
            .sorted { ($0.change ?? .infinity, $0.title, $0.pay) < ($1.change ?? .infinity, $1.title, $1.pay) }
    }
}
