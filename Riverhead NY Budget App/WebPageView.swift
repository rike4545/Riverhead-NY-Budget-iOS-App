//
//  WebPageView.swift
//  Riverhead NY Budget App
//
//  Draws a page of the website from its data (WebPage.swift): the page's own words, cards, tables and charts, in its order,
//  with the app's type, colours and controls. A part that needs the website's own controls, such as a calculator, is drawn
//  by the screen when it has one (`tool`), and is otherwise a link to the live page.
//

import SwiftUI

/// A screen that is one of the website's pages. `name` is the page's address without its slashes: "reserves".
struct WebPageScreen<Top: View, Bottom: View>: View {
    private let name: String
    private let prompt: String?
    private let tool: @MainActor (String) -> AnyView?
    private let top: Top
    private let bottom: Bottom

    @State private var page: WebPage?
    @State private var isMissing = false
    @State private var query = ""

    /// `prompt` adds a search of the page, for a long list. `tool` gets the heading over a part that needs controls, and
    /// returns the app's own. `top` comes before the page's first piece and `bottom` after its last.
    init(
        _ name: String,
        prompt: String? = nil,
        tool: @escaping @MainActor (String) -> AnyView? = { _ in nil },
        @ViewBuilder top: () -> Top = { EmptyView() },
        @ViewBuilder bottom: () -> Bottom = { EmptyView() }
    ) {
        self.name = name
        self.prompt = prompt
        self.tool = tool
        self.top = top()
        self.bottom = bottom()
    }

    private var route: BudgetLiveRoute { BudgetLiveParityCatalog.route(at: "/\(name)/") }

    var body: some View {
        Group {
            if let page {
                if let prompt {
                    drawn(page).searchable(text: $query, prompt: prompt)
                } else {
                    drawn(page)
                }
            } else if isMissing {
                WebContentView(url: route.url, title: route.title)
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(RiverheadTheme.background)
                    .navigationTitle(route.title)
                    .navigationBarTitleDisplayMode(.inline)
            }
        }
        .task(id: name) {
            if page == nil { page = await WebPages.bundled(name) }
            if let newest = await WebPages.newest(name) { page = newest }
            if page == nil { isMissing = true }
        }
    }

    private func drawn(_ page: WebPage) -> some View {
        let topic = BudgetLiveTopic.allCases.first { $0.title == page.topic } ?? .help
        let context = WebPageContext(route: route, topic: topic, isSearchable: prompt != nil, tool: tool)
        let words = WebBlock.words(of: query)
        let blocks = words.isEmpty ? page.blocks : page.blocks.holding(words)
        return PageScroll(page.title, topic: topic, introWords: page.intro.words, plain: words.isEmpty ? page.plain.map { PlainEnglish($0) } : nil, isLong: true) {
            if words.isEmpty { top }
            if blocks.isEmpty {
                ContentUnavailableView.search(text: query)
            } else {
                WebBlocks(blocks: blocks, context: context)
            }
            if words.isEmpty { bottom }
        }
    }
}

/// The page a piece is on: for its colours, and for the parts only the website can do.
struct WebPageContext {
    let route: BudgetLiveRoute
    let topic: BudgetLiveTopic
    /// The app searches this page itself, so the website's own search box and filters are left out of it.
    let isSearchable: Bool
    let tool: @MainActor (String) -> AnyView?
}

/// The pieces of a page, one under another.
struct WebBlocks: View {
    let blocks: [WebBlock]
    let context: WebPageContext
    var isInCard = false

    var body: some View {
        ForEach(blocks.indices, id: \.self) { index in
            piece(at: index)
        }
    }

    @ViewBuilder
    private func piece(at index: Int) -> some View {
        switch blocks[index] {
        case .heading(let level, let text):
            WebHeading(text: text, level: level, isInCard: isInCard)
        case .text(let text, let isNote):
            WebWords(text: text, isNote: isNote)
        case .list(let items, let isOrdered):
            WebList(items: items, isOrdered: isOrdered)
        case .items(let items, _):
            ForEach(items.indices, id: \.self) { item in
                if isInCard {
                    VStack(alignment: .leading, spacing: 6) {
                        if item > 0 { Divider().padding(.bottom, 4) }
                        WebBlocks(blocks: items[item], context: context, isInCard: true)
                    }
                } else {
                    WebCard(tone: .plain, isInCard: false) { WebBlocks(blocks: items[item], context: context, isInCard: true) }
                }
            }
        case .tiles(let tiles):
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 148), spacing: 10, alignment: .top)], spacing: 10) {
                ForEach(tiles.indices, id: \.self) { tile in
                    FigureTile(value: tiles[tile].value, label: tiles[tile].label, note: tiles[tile].note?.plain, topic: isInCard ? nil : context.topic)
                }
            }
        case .facts(let rows):
            if isInCard {
                WebFacts(rows: rows)
            } else {
                WebCard(tone: .plain, isInCard: false) { WebFacts(rows: rows) }
            }
        case .table(let table):
            if isInCard {
                WebTableView(table: table)
            } else {
                WebCard(tone: .plain, isInCard: false) { WebTableView(table: table) }
            }
        case .card(let tone, let isTool, let inside):
            if isTool, !context.isSearchable {
                WebToolCard(name: Self.name(of: inside) ?? heading(before: index), inside: inside, context: context, isInCard: isInCard)
            } else {
                WebCard(tone: tone, isInCard: isInCard) { WebBlocks(blocks: inside, context: context, isInCard: true) }
            }
        case .more(let title, let fact, let inside):
            WebMore(title: title, fact: fact, blocks: inside, context: context, isInCard: isInCard)
        case .chart(let chart):
            if isInCard {
                WebChartView(chart: chart, context: context)
            } else {
                WebCard(tone: .plain, isInCard: false) { WebChartView(chart: chart, context: context) }
            }
        case .quote(let inside):
            WebCard(tone: .inset, isInCard: true) { WebBlocks(blocks: inside, context: context, isInCard: true) }
        case .links(let links):
            if isInCard {
                WebLinks(links: links)
            } else {
                WebCard(tone: .plain, isInCard: false) { WebLinks(links: links) }
            }
        case .source(let status, let text):
            WebSource(status: status, text: text)
        case .strips(let rows):
            WebStrips(rows: rows, colors: context.topic.colors)
        case .plain(let box):
            WebPlainBox(box: PlainEnglish(box), isInCard: isInCard)
        case .unknown:
            EmptyView()
        }
    }

    /// The first heading in a box, or its first words.
    private static func name(of blocks: [WebBlock]) -> String? {
        for block in blocks {
            if case .heading(_, let text) = block { return text }
        }
        return nil
    }

    private func heading(before index: Int) -> String {
        for block in blocks[..<index].reversed() {
            if case .heading(_, let text) = block { return text }
        }
        return ""
    }
}

// MARK: - Words

private struct WebHeading: View {
    let text: String
    let level: Int
    let isInCard: Bool

    var body: some View {
        Text(text)
            .font(font)
            .foregroundStyle(RiverheadTheme.title)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.top, isInCard ? 0 : 8)
            .accessibilityAddTraits(.isHeader)
    }

    private var font: Font {
        switch level {
        case ...2: isInCard ? .title3.bold() : .title2.bold()
        case 3: isInCard ? .headline : .title3.bold()
        default: isInCard ? .subheadline.bold() : .headline
        }
    }
}

private struct WebWords: View {
    let text: WebText
    let isNote: Bool

    var body: some View {
        Text(text.words)
            .font(isNote ? .footnote : .callout)
            .foregroundStyle(isNote ? RiverheadTheme.textSecondary : RiverheadTheme.textBody)
            .tint(RiverheadTheme.link)
            .fixedSize(horizontal: false, vertical: true)
    }
}

private struct WebList: View {
    let items: [WebText]
    let isOrdered: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(items.indices, id: \.self) { index in
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(isOrdered ? "\(index + 1)." : "•")
                        .monospacedDigit()
                        .foregroundStyle(.muted)
                        .accessibilityHidden(!isOrdered)
                    Text(items[index].words)
                        .foregroundStyle(RiverheadTheme.textBody)
                        .tint(RiverheadTheme.link)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .font(.callout)
                .accessibilityElement(children: .combine)
            }
        }
    }
}

/// Where a figure comes from and what kind of figure it is.
private struct WebSource: View {
    let status: String
    let text: WebText

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 7) {
            Image(systemName: symbol)
                .foregroundStyle(tint)
                .accessibilityHidden(true)
            Text("\(Text(name + ".").bold().foregroundStyle(tint)) \(Text(text.words))")
        }
        .font(.footnote)
        .foregroundStyle(.muted)
        .tint(RiverheadTheme.link)
        .fixedSize(horizontal: false, vertical: true)
    }

    private var name: String {
        switch status {
        case "official": "Official source"
        case "projected": "Projected"
        default: "Calculated from source data"
        }
    }

    private var symbol: String {
        switch status {
        case "official": "checkmark.seal"
        case "projected": "chart.line.uptrend.xyaxis"
        default: "function"
        }
    }

    private var tint: Color {
        switch status {
        case "official": .inkGreen
        case "projected": .inkOrange
        default: .inkBlue
        }
    }
}

// MARK: - Boxes

/// A box in one of the website's colours.
struct WebCard<Content: View>: View {
    let tone: WebTone
    let isInCard: Bool
    @ViewBuilder let content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 10) { content }
            .padding(isInCard ? 13 : 17)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(fill, in: shape)
            .overlay(shape.strokeBorder(line, lineWidth: 1))
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: isInCard ? 11 : RiverheadTheme.Radius.card, style: .continuous)
    }

    private var fill: Color {
        switch tone {
        case .plain: RiverheadTheme.Surface.card
        case .inset: RiverheadTheme.insetFill
        case .info: RiverheadTheme.infoFill
        case .warn: RiverheadTheme.warnFill
        case .good: RiverheadTheme.goodFill
        case .bad: RiverheadTheme.badFill
        }
    }

    private var line: Color {
        switch tone {
        case .plain, .inset: RiverheadTheme.softBorder
        case .info: RiverheadTheme.infoLine
        case .warn: RiverheadTheme.warnLine
        case .good: RiverheadTheme.goodLine
        case .bad: RiverheadTheme.badLine
        }
    }
}

/// A further "In plain English" box inside a page.
private struct WebPlainBox: View {
    let box: PlainEnglish
    let isInCard: Bool

    var body: some View {
        WebCard(tone: .info, isInCard: isInCard) {
            Text(box.title)
                .font(.headline)
                .foregroundStyle(RiverheadTheme.title)
                .accessibilityAddTraits(.isHeader)
            ForEach(box.answer.indices, id: \.self) { index in
                Text(box.answer[index])
                    .font(.callout)
            }
            ForEach(box.tips) { tip in
                Text("\(Text("\(tip.label):").bold().foregroundStyle(RiverheadTheme.title)) \(Text(tip.text))")
                    .font(.subheadline)
            }
        }
        .foregroundStyle(RiverheadTheme.infoInk)
        .tint(RiverheadTheme.link)
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// A part of a page that needs controls: the app's own, or a way to the website's.
private struct WebToolCard: View {
    let name: String
    let inside: [WebBlock]
    let context: WebPageContext
    let isInCard: Bool

    var body: some View {
        if let own = context.tool(name) {
            own
        } else {
            WebCard(tone: .plain, isInCard: isInCard) {
                if case .heading(_, let text)? = inside.first(where: { if case .heading = $0 { true } else { false } }) {
                    WebHeading(text: text, level: 2, isInCard: true)
                }
                NavigationLink {
                    WebContentView(url: context.route.url, title: context.route.title)
                } label: {
                    PageLinkLabel(title: "Use this part on the website", detail: "It has boxes to fill in or choices to make. The live page opens here in the app.")
                }
                .buttonStyle(.plain)
            }
        }
    }
}

/// A section that is folded until it is tapped.
private struct WebMore: View {
    let title: String
    let fact: WebText?
    let blocks: [WebBlock]
    let context: WebPageContext
    let isInCard: Bool

    @State private var isOpen = false

    /// A section that holds one plain box needs no box inside its own, nor its name twice.
    private var inside: [WebBlock] {
        var pieces = blocks
        if pieces.count == 1, case .card(.plain, false, let only) = pieces[0] { pieces = only }
        if case .heading(_, let text)? = pieces.first, text == title { pieces.removeFirst() }
        return pieces
    }

    var body: some View {
        WebCard(tone: isInCard ? .inset : .plain, isInCard: isInCard) {
            Button {
                withMotionAnimation { isOpen.toggle() }
            } label: {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(title)
                            .font(.subheadline.bold())
                            .foregroundStyle(RiverheadTheme.title)
                        if let fact {
                            Text(fact.words)
                                .font(.footnote)
                                .foregroundStyle(RiverheadTheme.textBody)
                        }
                    }
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                    Image(systemName: "chevron.down")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(RiverheadTheme.link)
                        .rotationEffect(.degrees(isOpen ? 180 : 0))
                        .accessibilityHidden(true)
                }
                .frame(minHeight: 30)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(isOpen ? "Open" : "Closed")
            if isOpen {
                Divider()
                WebBlocks(blocks: inside, context: context, isInCard: true)
            }
        }
    }
}

// MARK: - Figures

/// Names and figures, a line each, some with a bar.
private struct WebFacts: View {
    let rows: [WebFact]

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            ForEach(rows.indices, id: \.self) { index in
                let row = rows[index]
                if let width = row.width {
                    BarRow(label: row.name.plain, value: row.value.plain, share: width / 100, color: RiverheadTheme.Series.named(row.color))
                } else {
                    WebPair(name: Text(row.name.words), value: row.value)
                }
            }
        }
    }
}

/// A name and what it is worth: side by side when the figure is short, and one over the other when it is not.
private struct WebPair: View {
    let name: Text
    let value: WebText

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Group {
            if value.plain.count <= 18, !typeSize.isAccessibilitySize {
                HStack(alignment: .firstTextBaseline, spacing: 14) {
                    name.foregroundStyle(RiverheadTheme.textBody)
                    Spacer(minLength: 0)
                    Text(value.words)
                        .fontWeight(.semibold)
                        .monospacedDigit()
                        .multilineTextAlignment(.trailing)
                        .fixedSize()
                }
            } else if value.plain.count <= 60 {
                VStack(alignment: .leading, spacing: 2) {
                    name.foregroundStyle(RiverheadTheme.textBody)
                    Text(value.words).fontWeight(.semibold)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                // A term and its meaning.
                VStack(alignment: .leading, spacing: 3) {
                    name.bold().foregroundStyle(RiverheadTheme.title)
                    Text(value.words).foregroundStyle(RiverheadTheme.textBody)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .font(.subheadline)
        .foregroundStyle(.primary)
        .tint(RiverheadTheme.link)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }
}

/// A table. One that fits is drawn as it is, one of short figures scrolls sideways, and one with sentences in it becomes a
/// list, a row at a time, as on the website at this width.
struct WebTableView: View {
    private enum Layout { case grid, scroll, list }

    let table: WebTable
    @State private var showsAll = false
    @Environment(\.dynamicTypeSize) private var typeSize

    /// How many rows a long table shows at first.
    private static let first = 20

    private var rows: ArraySlice<WebTable.Row> {
        showsAll || table.rows.count <= Self.first + 5 ? table.rows[...] : table.rows.prefix(Self.first)
    }

    private var layout: Layout {
        let count = max(table.columns.count, table.rows.map(\.cells.count).max() ?? 0)
        guard count > 1, !typeSize.isAccessibilitySize else { return .list }
        // The longest line of each column after the first, in letters. The first can wrap.
        let widths = (1..<count).map { column in
            table.rows.compactMap { column < $0.cells.count ? $0.cells[column].plain.split(separator: "\n").map(\.count).max() : nil }.max() ?? 0
        }
        if widths.contains(where: { $0 > 22 }) { return .list }
        let needed = widths.reduce(0) { $0 + CGFloat(max($1, 5)) * 7.8 + 10 }
        return needed <= 215 ? .grid : .scroll
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            if let title = table.title {
                Text(title)
                    .font(.subheadline)
                    .foregroundStyle(RiverheadTheme.textBody)
                    .fixedSize(horizontal: false, vertical: true)
            }
            switch layout {
            case .grid:
                grid(firstColumn: nil)
            case .scroll:
                ScrollView(.horizontal) {
                    grid(firstColumn: 128).padding(.bottom, 8)
                }
                .scrollIndicatorsFlash(onAppear: true)
            case .list:
                VStack(alignment: .leading, spacing: 12) {
                    ForEach(rows.indices, id: \.self) { index in
                        if index > rows.startIndex { Divider() }
                        listed(rows[index])
                    }
                }
            }
            if rows.count < table.rows.count {
                Button("Show all \(table.rows.count) rows") { withMotionAnimation { showsAll = true } }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(RiverheadTheme.link)
                    .frame(minHeight: 44)
            }
        }
    }

    /// `firstColumn` is the names' width in a table that scrolls; otherwise they take what the figures leave.
    private func grid(firstColumn: CGFloat?) -> some View {
        Grid(alignment: .topTrailing, horizontalSpacing: 12, verticalSpacing: 9) {
            if table.columns.contains(where: { !$0.isEmpty }) {
                GridRow(alignment: .bottom) {
                    ForEach(table.columns.indices, id: \.self) { column in
                        Text(table.columns[column])
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.muted)
                            .multilineTextAlignment(column == 0 ? .leading : .trailing)
                            .modifier(FirstColumn(isFirst: column == 0, width: firstColumn))
                            .gridColumnAlignment(column == 0 ? .leading : .trailing)
                    }
                }
                .accessibilityHidden(true)
            }
            ForEach(rows.indices, id: \.self) { index in
                let row = rows[index]
                Divider().gridCellUnsizedAxes(.horizontal).accessibilityHidden(true)
                GridRow {
                    ForEach(row.cells.indices, id: \.self) { column in
                        Text(row.cells[column].words)
                            .fontWeight(row.strong == true ? .bold : (column == 0 ? .semibold : .regular))
                            .monospacedDigit()
                            .multilineTextAlignment(column == 0 ? .leading : .trailing)
                            .fixedSize(horizontal: column > 0, vertical: true)
                            .modifier(FirstColumn(isFirst: column == 0, width: firstColumn))
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.primary)
                .tint(RiverheadTheme.link)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(spoken(row))
            }
        }
    }

    private struct FirstColumn: ViewModifier {
        let isFirst: Bool
        let width: CGFloat?

        func body(content: Content) -> some View {
            if isFirst, let width {
                content.frame(width: width, alignment: .leading)
            } else if isFirst {
                content.frame(maxWidth: .infinity, alignment: .leading)
            } else {
                content
            }
        }
    }

    private func listed(_ row: WebTable.Row) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            if let name = row.cells.first {
                Text(name.words)
                    .font(.subheadline.bold())
                    .foregroundStyle(RiverheadTheme.title)
                    .fixedSize(horizontal: false, vertical: true)
            }
            ForEach(Array(row.cells.enumerated().dropFirst()), id: \.offset) { column, cell in
                if !cell.plain.isEmpty {
                    let name = column < table.columns.count ? table.columns[column] : ""
                    if name.isEmpty {
                        WebWords(text: cell, isNote: false)
                    } else {
                        WebPair(name: Text(name.replacingOccurrences(of: "\n", with: " ")), value: cell)
                    }
                }
            }
        }
        .tint(RiverheadTheme.link)
    }

    private func spoken(_ row: WebTable.Row) -> String {
        row.cells.enumerated().map { column, cell in
            let name = column > 0 && column < table.columns.count ? table.columns[column] : ""
            return name.isEmpty ? cell.plain : "\(name): \(cell.plain)"
        }
        .joined(separator: ", ")
        .replacingOccurrences(of: "\n", with: " ")
    }
}

/// A row of bars a year, one bar for each meeting: short for there, taller for part of it, and tallest for missed.
private struct WebStrips: View {
    let rows: [WebStrip]
    let colors: BudgetLiveTopic.Colors

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(rows.indices, id: \.self) { index in
                let row = rows[index]
                HStack(alignment: .bottom, spacing: 10) {
                    if let label = row.label {
                        Text(label)
                            .font(.footnote.weight(.semibold))
                            .frame(width: 36, alignment: .leading)
                    }
                    VStack(alignment: .leading, spacing: 3) {
                        bars(Array(row.marks))
                        if row.label != nil { words(row) }
                    }
                    if row.label == nil { words(row) }
                }
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func words(_ row: WebStrip) -> some View {
        Text("\(row.text)\(row.note.map { ": \($0)" } ?? "")")
            .font(.footnote)
            .foregroundStyle(RiverheadTheme.textBody)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func bars(_ marks: [Character]) -> some View {
        HStack(alignment: .bottom, spacing: 2) {
            ForEach(marks.indices, id: \.self) { index in
                RoundedRectangle(cornerRadius: 1.5, style: .continuous)
                    .fill(marks[index] == "2" ? RiverheadTheme.title : marks[index] == "1" ? colors.mark : marks[index] == "0" ? colors.line : .clear)
                    .frame(maxWidth: 7)
                    .frame(height: marks[index] == "2" ? 20 : marks[index] == "1" ? 13 : 7)
            }
        }
        .frame(height: 20, alignment: .bottom)
        .accessibilityHidden(true)
    }
}

// MARK: - Links

/// Links on lines of their own: one of the website's pages opens as the app opens it, and any other in the browser.
private struct WebLinks: View {
    let links: [WebLink]

    var body: some View {
        VStack(spacing: 0) {
            ForEach(links.indices, id: \.self) { index in
                if index > 0 { Divider() }
                row(links[index])
            }
        }
    }

    @ViewBuilder
    private func row(_ link: WebLink) -> some View {
        if let url = WebPage.url(link.href) {
            if let route = BudgetLiveParityCatalog.route(to: url) {
                NavigationLink { parityDestination(for: route) } label: { PageLinkLabel(title: link.title, detail: link.detail) }
                    .buttonStyle(.plain)
            } else {
                Link(destination: url) { PageLinkLabel(title: link.title, detail: link.detail, symbol: "arrow.up.right") }
                    .buttonStyle(.plain)
            }
        }
    }
}
