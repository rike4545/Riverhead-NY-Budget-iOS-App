//
//  WebPage.swift
//  Riverhead NY Budget App
//
//  A page of the website as data: its title, introduction, words, tables and charts, in the page's own order. The website
//  writes one file for each page when it is built (web/scripts/page-data.mjs in its repository), so a screen drawn from one
//  says what the page says. The app carries a copy of the pages it draws (page-<name>.json, refreshed by sync-web-data.yml)
//  and asks the website for a newer one when a screen opens.
//

import SwiftUI

/// Words with their bold, italics and links: a plain string in the data, or a list of strings and runs.
struct WebText: Decodable, Hashable, Sendable {
    let words: AttributedString
    let plain: String

    private struct Run: Decodable {
        let text: String
        let isBold: Bool
        let isItalic: Bool
        let href: String?

        private enum Keys: String, CodingKey { case t, b, i, href }

        init(from decoder: any Decoder) throws {
            if let string = try? decoder.singleValueContainer().decode(String.self) {
                text = string
                isBold = false
                isItalic = false
                href = nil
            } else {
                let box = try decoder.container(keyedBy: Keys.self)
                text = try box.decode(String.self, forKey: .t)
                isBold = try box.decodeIfPresent(Bool.self, forKey: .b) ?? false
                isItalic = try box.decodeIfPresent(Bool.self, forKey: .i) ?? false
                href = try box.decodeIfPresent(String.self, forKey: .href)
            }
        }
    }

    init(_ text: String) {
        self.init(AttributedString(text))
    }

    private init(_ words: AttributedString) {
        self.words = words
        plain = String(words.characters)
    }

    init(from decoder: any Decoder) throws {
        let box = try decoder.singleValueContainer()
        if let text = try? box.decode(String.self) {
            self.init(text)
            return
        }
        var built = AttributedString()
        for run in try box.decode([Run].self) {
            var part = AttributedString(run.text)
            var look: InlinePresentationIntent = []
            if run.isBold { look.insert(.stronglyEmphasized) }
            if run.isItalic { look.insert(.emphasized) }
            if !look.isEmpty { part.inlinePresentationIntent = look }
            if let href = run.href, let url = WebPage.url(href) { part.link = url }
            built += part
        }
        self.init(built)
    }
}

/// One page.
struct WebPage: Decodable, Sendable {
    static let site = "https://rike4545.github.io/Riverhead-NY-Budget-Web-App"

    let path: String
    let title: String
    let intro: WebText
    let topic: String?
    let plain: WebPlain?
    let blocks: [WebBlock]

    /// The full address of a link in the data, which gives the website's own pages as "/reserves/".
    static func url(_ href: String) -> URL? {
        URL(string: href.hasPrefix("/") ? site + href : href)
    }
}

/// The website's home page: what is new on it, and the fact each topic is introduced with.
struct WebHome: Decodable, Sendable {
    struct Fact: Decodable, Sendable {
        let topic: String
        let figure: String
        let text: String
        /// The page the fact comes from.
        let title: String
        let href: String
        /// A bar for a figure that is a part of something, and a mark on it, as percentages.
        let share: Double?
        let mark: Double?
    }

    let fresh: [WebLink]
    let facts: [Fact]
}

/// An "In plain English" box and the words it explains.
struct WebPlain: Decodable, Sendable {
    struct Tip: Decodable, Sendable {
        let label: String
        let text: WebText
    }

    let title: String
    let blocks: [WebBlock]
    let tips: [Tip]?
}

/// A piece of a page.
indirect enum WebBlock: Decodable, Sendable {
    case heading(level: Int, text: String)
    case text(WebText, isNote: Bool)
    case list([WebText], isOrdered: Bool)
    case items([[WebBlock]], isOrdered: Bool)
    case tiles([WebTile])
    case facts([WebFact])
    case table(WebTable)
    case card(tone: WebTone, isTool: Bool, blocks: [WebBlock])
    case more(title: String, fact: WebText?, blocks: [WebBlock])
    case chart(WebChart)
    case quote([WebBlock])
    case links([WebLink])
    case source(status: String, text: WebText)
    case strips([WebStrip])
    case plain(WebPlain)
    /// A kind of piece this version of the app does not know. It is left out.
    case unknown

    private enum Keys: String, CodingKey {
        case type, level, text, note, items, ordered, tiles, rows, tone, tool, blocks, title, fact, links, status
    }

    init(from decoder: any Decoder) throws {
        let box = try decoder.container(keyedBy: Keys.self)
        func flag(_ key: Keys) throws -> Bool { try box.decodeIfPresent(Bool.self, forKey: key) ?? false }
        switch try box.decode(String.self, forKey: .type) {
        case "heading": self = .heading(level: try box.decode(Int.self, forKey: .level), text: try box.decode(String.self, forKey: .text))
        case "text": self = .text(try box.decode(WebText.self, forKey: .text), isNote: try flag(.note))
        case "list": self = .list(try box.decode([WebText].self, forKey: .items), isOrdered: try flag(.ordered))
        case "items": self = .items(try box.decode([[WebBlock]].self, forKey: .items), isOrdered: try flag(.ordered))
        case "tiles": self = .tiles(try box.decode([WebTile].self, forKey: .tiles))
        case "facts": self = .facts(try box.decode([WebFact].self, forKey: .rows))
        case "table": self = .table(try WebTable(from: decoder))
        case "card":
            self = .card(tone: WebTone(rawValue: try box.decodeIfPresent(String.self, forKey: .tone) ?? "plain") ?? .plain, isTool: try flag(.tool), blocks: try box.decode([WebBlock].self, forKey: .blocks))
        case "more":
            self = .more(title: try box.decode(String.self, forKey: .title), fact: try box.decodeIfPresent(WebText.self, forKey: .fact), blocks: try box.decode([WebBlock].self, forKey: .blocks))
        case "chart": self = .chart(try WebChart(from: decoder))
        case "quote": self = .quote(try box.decode([WebBlock].self, forKey: .blocks))
        case "links": self = .links(try box.decode([WebLink].self, forKey: .links))
        case "source": self = .source(status: try box.decode(String.self, forKey: .status), text: try box.decode(WebText.self, forKey: .text))
        case "strips": self = .strips(try box.decode([WebStrip].self, forKey: .rows))
        case "plain": self = .plain(try WebPlain(from: decoder))
        default: self = .unknown
        }
    }
}

/// What a box on the website says by its colour.
enum WebTone: String, Sendable {
    case plain, inset, info, warn, good, bad
}

/// One large figure, what it is, and a note.
struct WebTile: Decodable, Sendable {
    let label: String
    let value: String
    let note: WebText?
}

/// A name and its figure on one line, some with a bar.
struct WebFact: Decodable, Sendable {
    let name: WebText
    let value: WebText
    let width: Double?
    let color: String?
}

/// A row of small bars, one for each meeting of a year: 0 for there, 1 for part of it, 2 for missed.
struct WebStrip: Decodable, Sendable {
    let label: String?
    let text: String
    let note: String?
    let marks: String
}

struct WebLink: Decodable, Sendable {
    let title: String
    let detail: String?
    let href: String
}

struct WebTable: Decodable, Sendable {
    struct Row: Decodable, Sendable {
        let cells: [WebText]
        let strong: Bool?
    }

    let title: String?
    let columns: [String]
    let rows: [Row]
}

/// A chart, as the website lays it out: every length and place is a percentage of the plot, and every colour a name.
struct WebChart: Decodable, Sendable {
    struct Key: Decodable, Sendable {
        let label: String
        let color: String?
        let hatched: Bool?
    }

    /// Bars in rows, in one or more parts, with a mark for a limit in some.
    struct Bar: Decodable, Sendable {
        struct Part: Decodable, Sendable {
            let width: Double
            let color: String?
        }

        let label: String
        let value: String
        let parts: [Part]
        let mark: Double?
        let note: String?
        let strong: Bool?
        let hatched: Bool?
    }

    struct Column: Decodable, Sendable {
        let label: String
        let sub: String?
        let value: String
        let from: Double
        let height: Double
        let color: String?
        let strong: Bool?
        let hatched: Bool?
    }

    struct Line: Decodable, Sendable {
        let label: String
        let color: String?
        let points: [[Double]]
        let ends: String?
        let area: Bool?
    }

    struct Mark: Decodable, Sendable {
        let at: Double
        let label: String
    }

    /// A bar to the left or right of zero.
    struct Split: Decodable, Sendable {
        let label: String
        let value: String
        let from: Double
        let width: Double
        let color: String?
    }

    /// A part of one bar that holds everything.
    struct Share: Decodable, Sendable {
        let label: String
        let share: Double
        let text: String
        let value: String
        let color: String?
        let note: String?
    }

    /// One box a year.
    struct Status: Decodable, Sendable {
        let label: String
        let mark: String
        let color: String?
        let meaning: String
    }

    let title: String
    let lede: WebText?
    let legend: [Key]?
    let bars: [Bar]?
    let columns: [Column]?
    let lines: [Line]?
    let ticks: [Mark]?
    let labels: [Mark]?
    let split: [Split]?
    let stack: [Share]?
    let status: [Status]?
    /// Where zero is, and where a line across the chart is.
    let zero: Double?
    let line: Double?
    /// What the line or the marks stand for.
    let key: String?
    let table: WebTable?
    let note: String?
    let source: WebText?
}

// MARK: - Searching a page

extension WebBlock {
    /// A search, as the words to look for: small letters, no accents.
    static func words(of query: String) -> [String] {
        folded(query).split(whereSeparator: \.isWhitespace).map(String.init)
    }

    private static func folded(_ text: String) -> String {
        text.replacingOccurrences(of: "’", with: "'").folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
    }

    private static func holds(_ text: String, _ words: [String]) -> Bool {
        let text = folded(text)
        return words.allSatisfy { text.contains($0) }
    }

    /// Everything it says.
    private var said: String {
        switch self {
        case .heading(_, let text): text
        case .text(let text, _): text.plain
        case .source(_, let text): text.plain
        case .list(let items, _): items.map(\.plain).joined(separator: " ")
        case .items(let items, _): items.map { $0.map(\.said).joined(separator: " ") }.joined(separator: " ")
        case .tiles(let tiles): tiles.map { "\($0.value) \($0.label) \($0.note?.plain ?? "")" }.joined(separator: " ")
        case .facts(let rows): rows.map { "\($0.name.plain) \($0.value.plain)" }.joined(separator: " ")
        case .table(let table): table.rows.map { $0.cells.map(\.plain).joined(separator: " ") }.joined(separator: " ")
        case .card(_, _, let blocks): blocks.map(\.said).joined(separator: " ")
        case .quote(let blocks): blocks.map(\.said).joined(separator: " ")
        case .more(let title, let fact, let blocks): "\(title) \(fact?.plain ?? "") \(blocks.map(\.said).joined(separator: " "))"
        case .chart(let chart): chart.title
        case .strips(let rows): rows.map { "\($0.label ?? "") \($0.text) \($0.note ?? "")" }.joined(separator: " ")
        case .links(let links): links.map { "\($0.title) \($0.detail ?? "")" }.joined(separator: " ")
        case .plain(let box): "\(box.title) \(box.blocks.map(\.said).joined(separator: " "))"
        case .unknown: ""
        }
    }

    /// What is left of it in a search: a list keeps the entries that hold every word, and anything else stays or goes whole.
    fileprivate func holding(_ words: [String]) -> WebBlock? {
        switch self {
        case .facts(let rows):
            let found = rows.filter { Self.holds("\($0.name.plain) \($0.value.plain)", words) }
            return found.isEmpty ? nil : .facts(found)
        case .table(let table):
            let found = table.rows.filter { Self.holds($0.cells.map(\.plain).joined(separator: " "), words) }
            return found.isEmpty ? nil : .table(WebTable(title: table.title, columns: table.columns, rows: found))
        case .list(let items, let isOrdered):
            let found = items.filter { Self.holds($0.plain, words) }
            return found.isEmpty ? nil : .list(found, isOrdered: isOrdered)
        case .items(let items, let isOrdered):
            let found = items.filter { Self.holds($0.map(\.said).joined(separator: " "), words) }
            return found.isEmpty ? nil : .items(found, isOrdered: isOrdered)
        case .card(let tone, _, let blocks):
            let entries = blocks.filter { if case .card = $0 { true } else { false } }.count
            if entries < 3 { return Self.holds(said, words) ? self : nil }
            let found = blocks.holding(words)
            return found.isEmpty ? nil : .card(tone: tone, isTool: false, blocks: found)
        case .more(let title, _, let blocks):
            // Opened, so that what was found can be seen.
            guard Self.holds(said, words) else { return nil }
            let found = blocks.holding(words)
            return .card(tone: .plain, isTool: false, blocks: [.heading(level: 3, text: title)] + (found.isEmpty ? blocks : found))
        default:
            return Self.holds(said, words) ? self : nil
        }
    }
}

extension [WebBlock] {
    /// The pieces that hold every word, each under the headings it was under.
    func holding(_ words: [String]) -> [WebBlock] {
        var kept: [WebBlock] = [], over: [(level: Int, heading: WebBlock)] = []
        for block in self {
            if case .heading(let level, _) = block {
                over.removeAll { $0.level >= level }
                over.append((level, block))
            } else if let found = block.holding(words) {
                kept += over.map(\.heading)
                over = []
                kept.append(found)
            }
        }
        return kept
    }
}

// MARK: - Getting a page

/// The app's own copy of a page, and the website's newer one.
enum WebPages {
    static func bundled(_ name: String) async -> WebPage? { await copy(of: name) }
    static func newest(_ name: String) async -> WebPage? { await download(name) }
    static func bundledHome() async -> WebHome? { await copy(of: "home") }
    static func newestHome() async -> WebHome? { await download("home") }

    private static func copy<Page: Decodable & Sendable>(of name: String) async -> Page? {
        await Task.detached(priority: .userInitiated) {
            [saved(name), Bundle.main.url(forResource: "page-\(name)", withExtension: "json")]
                .compactMap { $0 }
                .lazy
                .compactMap { try? Data(contentsOf: $0) }
                .compactMap { try? JSONDecoder().decode(Page.self, from: $0) }
                .first
        }.value
    }

    /// The page on the website, when there is a connection and it differs from the last copy.
    private static func download<Page: Decodable & Sendable>(_ name: String) async -> Page? {
        guard let url = URL(string: "\(WebPage.site)/data/pages/\(name).json"),
              let (data, response) = try? await URLSession.shared.data(from: url),
              (response as? HTTPURLResponse)?.statusCode == 200 else { return nil }
        return await Task.detached(priority: .utility) {
            let copies = [saved(name), Bundle.main.url(forResource: "page-\(name)", withExtension: "json")].compactMap { $0 }
            if let last = copies.lazy.compactMap({ try? Data(contentsOf: $0) }).first, last == data { return nil }
            guard let page = try? JSONDecoder().decode(Page.self, from: data) else { return nil }
            if let place = saved(name) {
                try? FileManager.default.createDirectory(at: place.deletingLastPathComponent(), withIntermediateDirectories: true)
                try? data.write(to: place, options: .atomic)
            }
            return page
        }.value
    }

    /// Where a downloaded copy goes. The folder is this version of the app's, so an update never reads an older copy than its own.
    private static func saved(_ name: String) -> URL? {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "0"
        return FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first?.appending(path: "website-pages-\(version)/\(name).json")
    }
}
