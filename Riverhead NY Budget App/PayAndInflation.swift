//
//  PayAndInflation.swift
//  Riverhead NY Budget App
//
//  Has Town pay kept up with prices? The data and the arithmetic behind
//  PayAndInflationView, the app's copy of the website's /pay-and-inflation/.
//
//  Two bundled files, both the website's: pay-and-inflation.json (what every
//  salary on the January 2026 list pays, what the same job paid in 2019 and each
//  person's own pay since, all before inflation) and price-index.json (the New
//  York-area Consumer Price Index by year). The arithmetic is the same as the
//  website's lib/pay-and-inflation.ts: an earlier year's pay times the rise in
//  prices since. Nothing worked out here is typed in.
//

import Foundation

// MARK: - The two files

struct PayAndInflationDocument: Decodable, Sendable {
    struct First: Decodable, Sendable {
        let year: Int
        let pay: Double
        /// Still at the same step, rank or title as in that year.
        let same: Bool
    }

    struct Salary: Decodable, Sendable {
        let name: String
        let title: String
        let step: String?
        let kind: PayAndInflation.Kind
        let pay: Double
        /// What the same step, rank, office or title paid in 2019.
        let then: Double?
        let note: String?
        let first: First?
        /// The person's own salary on each January list, by year.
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

    struct ListYear: Decodable, Sendable {
        let year: Int
        let salaries: Int
        let pay: Double
    }

    struct Office: Decodable, Sendable {
        let office: Double
        let text: String
    }

    let start: Int
    let now: Int
    let contracts: [Contract]
    let supervisor: Office
    let series: [Series]
    let lists: [ListYear]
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

    /// One row: a job, or a person. `was` is the earlier pay in today's dollars.
    struct Line: Identifiable, Sendable {
        let id: String
        let title: String
        let step: String?
        let kind: Kind
        var people: [String]
        let pay: Double
        let then: Double?
        let year: Int?
        let was: Double?
        /// How much more or less the pay buys, as a share: -0.05 is 5% less.
        let change: Double?
        let note: String?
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

    struct LinePoint: Identifiable, Sendable {
        let series: String
        let year: Int
        /// Buying power with 2019 as 100.
        let level: Double
        var id: String { "\(series) \(year)" }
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
        prices: Bundle.main.url(forResource: "price-index", withExtension: "json")
    )

    let start: Int
    let now: Int
    let contracts: [PayAndInflationDocument.Contract]
    let supervisor: PayAndInflationDocument.Office
    let jobLines: [Line]
    let personLines: [Line]
    let jobs: Tally
    let people: Tally
    let moved: Tally
    let stayed: Tally
    let all: Together
    let byKind: [Kind: Together]
    let bars: [Bar]
    let levels: [LinePoint]
    /// The whole January list in 2019, in today's dollars, and now.
    let listThen: (salaries: Int, pay: Double)
    let listNow: (salaries: Int, pay: Double)
    /// "January to November" while the year isn't over, or "the whole year".
    let pricesCover: String
    private let index: [Int: Double]

    /// Nil when a file is missing, doesn't decode, or has no prices for a year the pay needs.
    init?(pay: URL?, prices: URL?) {
        guard let pay, let prices,
              let payData = try? Data(contentsOf: pay), let priceData = try? Data(contentsOf: prices),
              let doc = try? JSONDecoder().decode(PayAndInflationDocument.self, from: payData),
              let priceDoc = try? JSONDecoder().decode(PriceIndexDocument.self, from: priceData)
        else { return nil }
        self.init(doc, priceDoc)
    }

    init?(_ doc: PayAndInflationDocument, _ prices: PriceIndexDocument) {
        var index: [Int: Double] = [:]
        for year in doc.start...doc.now {
            guard let y = prices.years[String(year)], y.index > 0 else { return nil }
            index[year] = y.index
        }
        let latest = index[doc.now]!
        func worth(_ year: Int) -> Double { latest / (index[year] ?? latest) }
        func change(_ pay: Double, _ was: Double, _ year: Int) -> Double { pay / (was * worth(year)) - 1 }

        start = doc.start
        now = doc.now
        contracts = doc.contracts
        supervisor = doc.supervisor
        self.index = index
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
                lines[key] = Line(id: key, title: s.title, step: s.step, kind: s.kind, people: [s.name], pay: s.pay, then: s.then,
                                  year: s.then == nil ? nil : doc.start, was: s.then.map { $0 * worth(doc.start) },
                                  change: s.then.map { change(s.pay, $0, doc.start) }, note: s.note, own: [])
            }
        }
        jobLines = order.compactMap { lines[$0] }
        personLines = doc.salaries.map { s in
            let own: [YearPay] = s.first.map { first in
                s.own.compactMap { year, pay in Int(year).map { ($0, pay) } }.sorted { $0.0 < $1.0 }
                    .map { YearPay(year: $0.0, pay: $0.1, kept: first.pay * worth(first.year) / worth($0.0)) }
            } ?? []
            return Line(id: "\(s.name)|\(s.title)", title: s.title, step: s.step, kind: s.kind, people: [s.name], pay: s.pay,
                        then: s.first?.pay, year: s.first?.year, was: s.first.map { $0.pay * worth($0.year) },
                        change: s.first.map { change(s.pay, $0.pay, $0.year) },
                        note: s.first == nil ? "First on the list in \(doc.now)." : nil, own: own)
        }

        func tally(_ changes: [Double]) -> Tally {
            let s = changes.sorted()
            let middle = s.isEmpty ? 0 : s.count % 2 == 1 ? s[s.count / 2] : (s[s.count / 2 - 1] + s[s.count / 2]) / 2
            return Tally(count: s.count, less: s.filter { Self.side($0) == .less }.count, even: s.filter { Self.side($0) == .even }.count,
                         more: s.filter { Self.side($0) == .more }.count, median: middle)
        }
        let compared = doc.salaries.filter { $0.then != nil }
        jobs = tally(compared.map { change($0.pay, $0.then!, doc.start) })
        let known = doc.salaries.filter { $0.first != nil }
        people = tally(known.map { change($0.pay, $0.first!.pay, $0.first!.year) })
        let sinceStart = known.filter { $0.first!.year == doc.start }
        moved = tally(sinceStart.filter { !$0.first!.same }.map { change($0.pay, $0.first!.pay, doc.start) })
        stayed = tally(sinceStart.filter { $0.first!.same }.map { change($0.pay, $0.first!.pay, doc.start) })

        func together(_ rows: [PayAndInflationDocument.Salary]) -> Together {
            Together(jobs: rows.count, then: rows.reduce(0) { $0 + $1.then! } * worth(doc.start), now: rows.reduce(0) { $0 + $1.pay })
        }
        all = together(compared)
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

        let names = ["civilian": "Civilian staff", "officer": "Officer, top step", "sergeant": "Sergeant", "council": "Council member"]
        levels = doc.series.flatMap { s -> [LinePoint] in
            guard let base = s.pay[String(doc.start)] else { return [] }
            return (doc.start...doc.now).compactMap { year in
                s.pay[String(year)].map { LinePoint(series: names[s.id] ?? s.id, year: year, level: $0 * worth(year) / (base * worth(doc.start)) * 100) }
            }
        }

        func list(_ year: Int) -> (salaries: Int, pay: Double)? {
            doc.lists.first { $0.year == year }.map { ($0.salaries, $0.pay * worth(year)) }
        }
        guard let then = list(doc.start), let latestList = list(doc.now) else { return nil }
        listThen = then
        listNow = latestList
    }

    /// How many of today's dollars one of `year`'s comes to.
    func worth(_ year: Int) -> Double {
        (index[now] ?? 1) / (index[year] ?? index[now] ?? 1)
    }

    /// How much higher prices were in `year` than the year before.
    func priceRise(_ year: Int) -> Double? {
        guard let now = index[year], let before = index[year - 1] else { return nil }
        return now / before - 1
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
