//
//  OfficeTerms.swift
//  Riverhead NY Budget App
//
//  Who holds each elected Town office, and until when, read from the file the
//  website uses (web/public/data/office-terms.json), which the daily sync
//  copies. No screen types a term's dates: the Council Scorecard and Town
//  History both take them from here, so a new term is entered once.
//

import Foundation

/// One person's term in one elected office. Days are as the file writes them, "2026-01-01".
struct OfficeTerm: Decodable, Hashable, Sendable {
    let last: String
    let name: String
    let office: String
    /// The election that filled the seat, or the day the Board filled a vacancy.
    let elected: String?
    let appointed: String?
    let starts: String
    let ends: String
    /// One year short, under the even-year election law.
    let shortened: Bool?
    /// The County has not certified the count yet.
    let unofficial: Bool?
    let note: String?

    var isOnBoard: Bool { office == "supervisor" || office == "council" }

    /// "2026", or "2026–2028".
    var years: String {
        let first = starts.prefix(4), last = ends.prefix(4)
        return first == last ? String(first) : "\(first)–\(last)"
    }

    /// The day the seat is next on the ballot: the election in the term's last year.
    var ballotDay: String { OfficeTerms.electionDay(Int(ends.prefix(4)) ?? 0) }
}

struct OfficeTerms: Decodable, Sendable {
    struct Office: Decodable, Sendable {
        let title: String
        let seats: Int
        let years: Int
    }

    /// The day the file was last checked against its sources.
    let checked: String
    let offices: [String: Office]
    let terms: [OfficeTerm]
    /// The month someone first joined the Board, when that was before the terms listed ("2010-01").
    let boardSince: [String: String]

    /// The order offices are listed in, the Board first.
    static let order = ["supervisor", "council", "clerk", "receiver", "highway", "assessor", "justice"]

    /// The bundled file. Empty if the bundle lacks it, so a screen says a term is not listed rather than guessing.
    static let bundled: OfficeTerms = {
        guard let url = Bundle.main.url(forResource: "office-terms", withExtension: "json", subdirectory: "BudgetHistory")
                ?? Bundle.main.url(forResource: "office-terms", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let file = try? JSONDecoder().decode(OfficeTerms.self, from: data) else {
            return OfficeTerms(checked: "", offices: [:], terms: [], boardSince: [:])
        }
        return file
    }()

    func title(_ term: OfficeTerm) -> String { offices[term.office]?.title ?? term.office }

    /// Everyone in office on a day: the Supervisor, the Council, then the other offices.
    func inOffice(on day: String = riverheadTodayKey()) -> [OfficeTerm] {
        let current = terms.filter { $0.starts <= day && day <= $0.ends }
        return Self.order.flatMap { office in current.filter { $0.office == office } }
    }

    /// A further term someone has already won, before the current one ends.
    func next(after term: OfficeTerm) -> OfficeTerm? {
        terms.first { $0.last == term.last && $0.office == term.office && $0.starts > term.ends }
    }

    /// Someone's Town Board term on a day, or the last one they served before it.
    func boardTerm(of last: String, on day: String = riverheadTodayKey()) -> OfficeTerm? {
        terms.filter { $0.last == last && $0.isOnBoard && $0.starts <= day }.max { $0.starts < $1.starts }
    }

    /// When someone first joined the Board: a day, or a month for the longest serving.
    func joinedBoard(_ last: String) -> String? {
        boardSince[last] ?? terms.filter { $0.last == last && $0.isOnBoard }.map(\.starts).min()
    }

    /// "Term ends December 31, 2026; re-elected through December 31, 2028", or nil for someone who
    /// is not in office. `name` is as a screen writes it, such as "James M. Wooten".
    func endsLine(_ name: String, on day: String = riverheadTodayKey()) -> String? {
        guard let term = inOffice(on: day).first(where: { name.hasSuffix($0.last) }) else { return nil }
        let line = "Term ends \(homeLongDate(term.ends))"
        guard let next = next(after: term) else { return line }
        return line + "; re-elected through \(homeLongDate(next.ends))"
            + (next.unofficial == true ? ", on a count the County still marks unofficial" : "")
    }

    // MARK: Days

    /// The Tuesday after the first Monday in November, "2028-11-07".
    static func electionDay(_ year: Int) -> String {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York") ?? .current
        let first = calendar.date(from: DateComponents(year: year, month: 11, day: 1, hour: 12)) ?? .distantPast
        // Sunday is 1, so this counts forward from the first Monday, which falls on November 1 to 7.
        let day = (9 - calendar.component(.weekday, from: first)) % 7 + 2
        return String(format: "%04d-11-%02d", year, day)
    }

    /// Noon in Riverhead on a day ("2026-01-01"), or on the first of a month ("2010-01").
    static func date(_ day: String) -> Date? {
        let parts = day.split(separator: "-").compactMap { Int($0) }
        guard parts.count >= 2 else { return nil }
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York") ?? .current
        return calendar.date(from: DateComponents(year: parts[0], month: parts[1], day: parts.count > 2 ? parts[2] : 1, hour: 12))
    }

    /// Whole days from today to a day such as an election: 1 all through the day before it, 0 on the day, negative after.
    /// It counts calendar days in Riverhead. Counting from the current time instead would lose a day every afternoon.
    static func daysUntil(_ day: Date, from now: Date = Date()) -> Int {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York") ?? .current
        return calendar.dateComponents([.day], from: calendar.startOfDay(for: now), to: calendar.startOfDay(for: day)).day ?? 0
    }
}
