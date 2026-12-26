//
//  PageFrame.swift
//  Riverhead NY Budget App
//
//  The website's page frame, for every screen: a band in the colour of the page's topic, with its title, what it is about
//  and the Town's outline; then "In plain English", which lies half over the band; then plain cards on a flat page. The
//  website's own is web/components/PageShell.tsx, PlainCallout.tsx and "Page frame" in web/app/site.css.
//
//  A screen that scrolls starts with `PageScroll`, one that is a list with `PageList`. Both take the title, the topic and
//  the page's one-sentence introduction, and put the title in the navigation bar once the band has scrolled away.
//

import SwiftUI

// MARK: - The website's words and fills

extension RiverheadTheme {
    /// Titles: `--rbl-title`.
    static let title: Color = web(0x1D405D, 0xD8E9F6)
    /// Running text: `--rbl-text-body`.
    static let textBody: Color = web(0x475569, 0xC2CFDB)
    /// Text on a topic's band: `--rbl-text-sub`.
    static let textSub: Color = web(0x44576A, 0xB4C3D1)
    /// Links: `--rbl-link`.
    static let link: Color = web(0x2563EB, 0x8ABAFF)
    /// A box inside a card: `--rbl-surface-2`.
    static let insetFill: Color = web(0xF8FAFC, 0x1C2A39)
    /// A box that answers or explains: `--rbl-info-bg`, its border and its words.
    static let infoFill: Color = web(0xEEF6FF, 0x1D3448)
    static let infoLine: Color = web(0xBCD9F5, 0x355D7D)
    static let infoInk: Color = web(0x1F3A52, 0xC7E2F7)
    /// A box that warns, one with good news and one with bad: `--rbl-warn-…`, `--rbl-success-…` and `--rbl-danger-…`.
    static let warnFill: Color = web(0xFFF8E6, 0x382F1B)
    static let warnLine: Color = web(0xD8B45A, 0x80652D)
    static let goodFill: Color = web(0xF0FDF4, 0x18352B)
    static let goodLine: Color = web(0xBBF7D0, 0x2F684D)
    static let badFill: Color = web(0xFEF2F2, 0x3A2025)
    static let badLine: Color = web(0xFECACA, 0x71343D)
    /// The empty part of a bar: `--rbl-track`.
    static let track: Color = web(0xE2E8F0, 0x35485B)

    /// The website's chart colours, in its order: `--rbl-series-…`. They are for bars, lines and areas, never for words.
    enum Series {
        static let blue: Color = RiverheadTheme.web(0x2E6FB7, 0x76B7F2)
        static let teal: Color = RiverheadTheme.web(0x109184, 0x5BD3C4)
        static let indigo: Color = RiverheadTheme.web(0x8158CC, 0xB5A0F5)
        static let gold: Color = RiverheadTheme.web(0xB98416, 0xE4BD68)
        static let violet: Color = RiverheadTheme.web(0xC2508F, 0xED8FC0)
        static let slate: Color = RiverheadTheme.web(0x64748B, 0xA9B8C8)
        static let all: [Color] = [blue, teal, gold, indigo, violet, slate]

        /// A colour by the name the website's page data gives it: "series-teal", "danger".
        static func named(_ name: String?) -> Color {
            switch name {
            case "series-teal": teal
            case "series-gold": gold
            case "series-indigo": indigo
            case "series-violet": violet
            case "series-slate": slate
            case "danger": .inkRed
            case "success": .inkGreen
            case "warn": .inkOrange
            default: blue
            }
        }
    }
}

/// Text with Markdown in it, such as `**bold**` and links. Text that is not valid Markdown is shown as it is.
func markdown(_ text: String) -> AttributedString {
    let options = AttributedString.MarkdownParsingOptions(interpretedSyntax: .inlineOnlyPreservingWhitespace)
    return (try? AttributedString(markdown: text, options: options)) ?? AttributedString(text)
}

// MARK: - In plain English

/// What a page says in a sentence or two, and what its words mean. The app's own can hold Markdown.
struct PlainEnglish {
    struct Tip: Identifiable {
        let label: String
        let text: AttributedString
        var id: String { label }
    }

    let title: String
    let answer: [AttributedString]
    let tips: [Tip]

    init(_ answer: String, tips: [(label: String, text: String)] = []) {
        title = "In plain English"
        self.answer = [markdown(answer)]
        self.tips = tips.map { Tip(label: $0.label, text: markdown($0.text)) }
    }

    /// The box on one of the website's pages.
    init(_ box: WebPlain) {
        title = box.title
        answer = box.blocks.compactMap { if case .text(let text, _) = $0 { text.words } else { nil } }
        tips = (box.tips ?? []).map { Tip(label: $0.label, text: $0.text.words) }
    }
}

struct PlainEnglishCard: View {
    let plain: PlainEnglish
    let topic: BudgetLiveTopic

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 5) {
                Text(plain.title)
                    .font(.headline)
                    .foregroundStyle(topic.colors.ink)
                    .accessibilityAddTraits(.isHeader)
                ForEach(plain.answer.indices, id: \.self) { index in
                    Text(plain.answer[index])
                        .font(.body)
                        .foregroundStyle(.primary)
                }
            }
            ForEach(plain.tips) { tip in
                Text("\(Text("\(tip.label):").bold().foregroundStyle(RiverheadTheme.title)) \(Text(tip.text))")
                    .font(.subheadline)
                    .foregroundStyle(RiverheadTheme.textBody)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .tint(RiverheadTheme.link)
        .riverheadCard(padding: 18)
    }
}

// MARK: - The band

/// The top of a page, in its topic's colour.
struct PageBand: View {
    let title: String
    let topic: BudgetLiveTopic
    let intro: AttributedString
    /// How far the first card lies over the band.
    var overlap: CGFloat = 0
    /// Whether it links to the topic's pages. A topic's own page does not.
    var showsTopic = true

    private var colors: BudgetLiveTopic.Colors { topic.colors }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.largeTitle.bold())
                .foregroundStyle(RiverheadTheme.title)
                .accessibilityAddTraits(.isHeader)
            Text(intro)
                .font(.callout)
                .tint(RiverheadTheme.link)
                .foregroundStyle(RiverheadTheme.textSub)
            HStack(alignment: .bottom, spacing: 12) {
                VStack(alignment: .leading, spacing: 10) {
                    if showsTopic { TopicChip(topic: topic) }
                    Text("Independent, unofficial project")
                        .font(.footnote)
                        .foregroundStyle(RiverheadTheme.textSub)
                }
                Spacer(minLength: 0)
                TownShape.outline
                    .fill(colors.line.opacity(0.55))
                    .overlay(TownShape.outline.stroke(colors.mark, style: StrokeStyle(lineWidth: 0.9, lineJoin: .round)))
                    .aspectRatio(TownShape.outline.aspectRatio, contentMode: .fit)
                    .frame(width: 112)
                    .accessibilityHidden(true)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 20 + overlap)
        .frame(maxWidth: .infinity, alignment: .leading)
        // The colour goes on far above the band, so it is behind the navigation bar and stays there when the page is pulled down.
        .background { colors.band.padding(.top, -1_000) }
        .overlay(alignment: .bottom) { colors.line.frame(height: 1) }
    }
}

/// The page's topic, which opens the list of the topic's pages, as on the website.
struct TopicChip: View {
    let topic: BudgetLiveTopic

    var body: some View {
        NavigationLink {
            BudgetLiveTopicView(topic: topic)
        } label: {
            HStack(spacing: 7) {
                Image(systemName: topic.systemImage)
                    .font(.footnote)
                    .accessibilityHidden(true)
                Text(topic.title)
                Image(systemName: "chevron.right")
                    .font(.caption2.weight(.bold))
                    .accessibilityHidden(true)
            }
            .font(.subheadline.weight(.bold))
            .foregroundStyle(topic.colors.ink)
            .padding(.horizontal, 12)
            .frame(minHeight: 38)
            .background(RiverheadTheme.Surface.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(topic.colors.mark, lineWidth: 1))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(topic.title), all pages")
    }
}

/// The band, with the plain-English card half over it.
private struct PageTop: View {
    static let overlap: CGFloat = 34

    let title: String
    let topic: BudgetLiveTopic
    let intro: AttributedString
    let plain: PlainEnglish?
    var showsTopic = true

    var body: some View {
        VStack(spacing: 0) {
            PageBand(title: title, topic: topic, intro: intro, overlap: plain == nil ? 0 : Self.overlap, showsTopic: showsTopic)
            if let plain {
                PlainEnglishCard(plain: plain, topic: topic)
                    .padding(.horizontal, 16)
                    .padding(.top, -Self.overlap)
            }
        }
    }
}

// MARK: - The page

/// A screen that scrolls: the band, then its cards.
struct PageScroll<Content: View>: View {
    private let title: String
    private let topic: BudgetLiveTopic
    private let intro: AttributedString
    private let plain: PlainEnglish?
    private let spacing: CGFloat
    private let isLong: Bool
    private let showsTopic: Bool
    private let content: Content

    init(_ title: String, topic: BudgetLiveTopic, intro: String, plain: PlainEnglish? = nil, spacing: CGFloat = 16, showsTopic: Bool = true, @ViewBuilder content: () -> Content) {
        self.init(title, topic: topic, introWords: markdown(intro), plain: plain, spacing: spacing, showsTopic: showsTopic, content: content)
    }

    /// A long page draws its cards as they come onto the screen.
    init(_ title: String, topic: BudgetLiveTopic, introWords: AttributedString, plain: PlainEnglish? = nil, spacing: CGFloat = 16, isLong: Bool = false, showsTopic: Bool = true, @ViewBuilder content: () -> Content) {
        self.title = title
        self.topic = topic
        self.intro = introWords
        self.plain = plain
        self.spacing = spacing
        self.isLong = isLong
        self.showsTopic = showsTopic
        self.content = content()
    }

    var body: some View {
        ScrollView {
            if isLong {
                LazyVStack(alignment: .leading, spacing: spacing) { cards }
            } else {
                VStack(alignment: .leading, spacing: spacing) { cards }
            }
        }
        .modifier(PageChrome(title: title))
    }

    @ViewBuilder
    private var cards: some View {
        PageTop(title: title, topic: topic, intro: intro, plain: plain, showsTopic: showsTopic)
        Group { content }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
        Color.clear.frame(height: 8).accessibilityHidden(true)
    }
}

/// A screen that is a list: the band, then its sections.
struct PageList<Content: View>: View {
    private let title: String
    private let topic: BudgetLiveTopic
    private let intro: AttributedString
    private let plain: PlainEnglish?
    private let content: Content

    init(_ title: String, topic: BudgetLiveTopic, intro: String, plain: PlainEnglish? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.topic = topic
        self.intro = markdown(intro)
        self.plain = plain
        self.content = content()
    }

    var body: some View {
        List {
            Section {
                PageTop(title: title, topic: topic, intro: intro, plain: plain)
                    .padding(.horizontal, -16) // out to the edges, past the list's own margins
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
            Group { content }
                .listRowBackground(RiverheadTheme.Surface.card)
                .headerProminence(.increased)
        }
        .listStyle(.insetGrouped)
        .listSectionSpacing(16)
        .scrollContentBackground(.hidden)
        .contentMargins(.horizontal, 16, for: .scrollContent)
        .contentMargins(.top, 0, for: .scrollContent)
        .modifier(PageChrome(title: title))
    }
}

/// The page's colour, its title in the navigation bar once the band's has scrolled away, and links to the website's pages
/// that open as the app opens them.
private struct PageChrome: ViewModifier {
    let title: String
    @State private var isPastTitle = false
    @State private var linked: BudgetLiveRoute?

    func body(content: Content) -> some View {
        content
            .background(RiverheadTheme.background)
            .onScrollGeometryChange(for: Bool.self) { $0.contentOffset.y + $0.contentInsets.top > 64 } action: { _, isPast in
                isPastTitle = isPast
            }
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
            .environment(\.openURL, OpenURLAction { url in
                guard let route = BudgetLiveParityCatalog.route(to: url) else { return .systemAction }
                linked = route
                return .handled
            })
            .navigationDestination(item: $linked) { parityDestination(for: $0) }
            .toolbar {
                ToolbarItem(placement: .principal) {
                    if isPastTitle {
                        Text(title)
                            .font(.headline)
                            .lineLimit(1)
                    } else {
                        Color.clear.frame(width: 1, height: 1).accessibilityHidden(true)
                    }
                }
            }
    }
}

// MARK: - Cards

/// A card with a heading, as the website sets them.
struct PageCard<Content: View>: View {
    private let title: String?
    private let subtitle: String?
    private let content: Content

    init(title: String? = nil, subtitle: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.subtitle = subtitle
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if title != nil || subtitle != nil {
                VStack(alignment: .leading, spacing: 4) {
                    if let title {
                        Text(title)
                            .font(.title3.bold())
                            .foregroundStyle(RiverheadTheme.title)
                            .accessibilityAddTraits(.isHeader)
                    }
                    if let subtitle {
                        Text(markdown(subtitle))
                            .font(.subheadline)
                            .foregroundStyle(RiverheadTheme.textBody)
                    }
                }
                .fixedSize(horizontal: false, vertical: true)
            }
            content
        }
        .riverheadCard(padding: 18)
    }
}

/// A heading between cards.
struct PageHeading: View {
    let title: String
    var detail: String?

    init(_ title: String, detail: String? = nil) {
        self.title = title
        self.detail = detail
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.title2.bold())
                .foregroundStyle(RiverheadTheme.title)
                .accessibilityAddTraits(.isHeader)
            if let detail {
                Text(markdown(detail))
                    .font(.subheadline)
                    .foregroundStyle(RiverheadTheme.textBody)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(.top, 6)
    }
}

/// One figure and what it is, in a pale box of the topic's colour.
struct FigureTile: View {
    let value: String
    let label: String
    var note: String?
    var topic: BudgetLiveTopic?

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.title2.bold())
                .monospacedDigit()
                .foregroundStyle(RiverheadTheme.title)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
            Text(label)
                .font(.subheadline)
                .foregroundStyle(RiverheadTheme.textBody)
            if let note {
                Text(note)
                    .font(.footnote)
                    .foregroundStyle(.muted)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .padding(12)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .background(topic?.colors.band ?? RiverheadTheme.insetFill, in: RoundedRectangle(cornerRadius: RiverheadTheme.Radius.control, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: RiverheadTheme.Radius.control, style: .continuous).strokeBorder(topic?.colors.line ?? RiverheadTheme.softBorder, lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}

/// Where a page's figures come from, at the end of it.
struct SourceNote: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(markdown(text))
            .font(.footnote)
            .foregroundStyle(.muted)
            .tint(RiverheadTheme.link)
            .fixedSize(horizontal: false, vertical: true)
    }
}
