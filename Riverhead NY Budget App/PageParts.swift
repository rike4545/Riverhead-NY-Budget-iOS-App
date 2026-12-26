//
//  PageParts.swift
//  Riverhead NY Budget App
//
//  The pieces the website builds its pages from, for the screens in the same frame (PageFrame.swift): money boxes, bars,
//  small tables and the "Get your own numbers first" kind of box.
//

import SwiftUI

/// Whole dollars: "$3,356".
func dollars(_ value: Double) -> String {
    value.formatted(.currency(code: "USD").precision(.fractionLength(0)))
}

/// A change in whole dollars, with its sign: "+$41", "−$3".
func signedDollars(_ value: Double) -> String {
    let rounded = value.rounded()
    return rounded == 0 ? "$0" : (rounded > 0 ? "+" : "−") + dollars(abs(rounded))
}

/// "1.2%".
func percent(_ value: Double, digits: Int = 1) -> String {
    value.formatted(.number.precision(.fractionLength(digits))) + "%"
}

/// A box that explains or answers, inside a card: the website's pale blue one.
struct InfoBox<Content: View>: View {
    private let title: String?
    private let content: Content

    init(_ title: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let title {
                Text(title)
                    .font(.subheadline.bold())
                    .foregroundStyle(RiverheadTheme.title)
            }
            content
        }
        .font(.subheadline)
        .foregroundStyle(RiverheadTheme.infoInk)
        .tint(RiverheadTheme.link)
        .fixedSize(horizontal: false, vertical: true)
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RiverheadTheme.infoFill, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(RiverheadTheme.infoLine, lineWidth: 1))
    }
}

/// Whole dollars typed into a box, as on the website's calculators.
struct DollarField: View {
    let label: String
    @Binding var value: Double
    var hint: String?
    /// What a screen reader calls the box, when the label starts with a number.
    var spoken: String?

    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label)
                .font(.subheadline.bold())
                .foregroundStyle(RiverheadTheme.title)
                .accessibilityHidden(true)
            HStack(spacing: 6) {
                Text("$")
                    .foregroundStyle(.muted)
                    .accessibilityHidden(true)
                TextField("0", value: $value, format: .number.precision(.fractionLength(0)))
                    .keyboardType(.numberPad)
                    .focused($isFocused)
                    .accessibilityLabel(spoken ?? label)
            }
            .font(.body.weight(.semibold))
            .monospacedDigit()
            .padding(.horizontal, 12)
            .frame(maxWidth: 260, minHeight: 46)
            .background(RiverheadTheme.Surface.card, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(isFocused ? RiverheadTheme.accent : RiverheadTheme.textSecondary, lineWidth: isFocused ? 2 : 1)
            )
            .toolbar {
                if isFocused {
                    ToolbarItemGroup(placement: .keyboard) {
                        Spacer()
                        Button("Done") { isFocused = false }
                    }
                }
            }
            if let hint {
                Text(hint)
                    .font(.footnote)
                    .foregroundStyle(.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// A small button that fills something in: "Use the median one-family home: $46,300".
struct ChipButton: View {
    let title: String
    let action: () -> Void

    init(_ title: String, action: @escaping () -> Void) {
        self.title = title
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(RiverheadTheme.link)
                .padding(.horizontal, 12)
                .frame(minHeight: 34)
                .background(RiverheadTheme.insetFill, in: Capsule())
                .overlay(Capsule().strokeBorder(RiverheadTheme.infoLine, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

/// One bar of a small chart: what it is, the bar, and its figure.
struct BarRow: View {
    let label: String
    let value: String
    /// How much of the row the bar fills, from 0 to 1.
    let share: Double
    var color: Color = RiverheadTheme.Series.blue
    var note: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text(label)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)
                Spacer(minLength: 10)
                Text(value)
                    .font(.subheadline.bold())
                    .monospacedDigit()
                    .foregroundStyle(RiverheadTheme.title)
            }
            GeometryReader { box in
                ZStack(alignment: .leading) {
                    Capsule().fill(RiverheadTheme.track)
                    Capsule().fill(color).frame(width: max(share > 0 ? 3 : 0, box.size.width * min(1, max(0, share))))
                }
            }
            .frame(height: 10)
            .accessibilityHidden(true)
            if let note {
                Text(note)
                    .font(.footnote)
                    .foregroundStyle(.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// A small table: a name and up to three figures on each line. The last line can be the total.
struct FigureTable: View {
    struct Line: Identifiable {
        let name: String
        let values: [String]
        var isTotal = false
        var id: String { name }
    }

    /// The headings: the names', then one for each figure.
    let columns: [String]
    let lines: [Line]

    var body: some View {
        Grid(alignment: .trailing, horizontalSpacing: 10, verticalSpacing: 9) {
            GridRow {
                ForEach(Array(columns.enumerated()), id: \.offset) { index, name in
                    Text(name)
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(.muted)
                        .gridColumnAlignment(index == 0 ? .leading : .trailing)
                        .frame(maxWidth: index == 0 ? .infinity : nil, alignment: .leading)
                }
            }
            .accessibilityHidden(true)
            ForEach(lines) { line in
                Divider().gridCellUnsizedAxes(.horizontal).accessibilityHidden(true)
                GridRow(alignment: .firstTextBaseline) {
                    Text(line.name)
                        .fontWeight(line.isTotal ? .bold : .semibold)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    ForEach(Array(line.values.enumerated()), id: \.offset) { _, value in
                        Text(value)
                            .monospacedDigit()
                            .fontWeight(line.isTotal ? .bold : .regular)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                }
                .font(.subheadline)
                .foregroundStyle(.primary)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(spoken(line))
            }
        }
    }

    private func spoken(_ line: Line) -> String {
        ([line.name] + zip(columns.dropFirst(), line.values).map { "\($0): \($1)" }).joined(separator: ", ")
    }
}

/// A link inside the app: its name, what it leads to and an arrow.
struct PageLinkLabel: View {
    let title: String
    var detail: String?
    var symbol = "chevron.right"

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(RiverheadTheme.link)
                if let detail {
                    Text(detail)
                        .font(.footnote)
                        .foregroundStyle(.muted)
                }
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Image(systemName: symbol)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.muted)
                .accessibilityHidden(true)
        }
        .padding(.vertical, 8)
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }
}

/// Links to more of the website's pages, each opening as the app opens it: natively where it can.
struct PageLinks: View {
    let title: String
    let routes: [BudgetLiveRoute]

    /// The pages at these paths, in this order.
    init(_ title: String, paths: [String]) {
        self.title = title
        self.routes = paths.compactMap { path in BudgetLiveParityCatalog.orderedRoutes.first { $0.path == path } }
    }

    var body: some View {
        PageCard(title: title) {
            VStack(spacing: 0) {
                ForEach(routes) { route in
                    NavigationLink {
                        parityDestination(for: route)
                    } label: {
                        PageLinkLabel(title: route.title, detail: route.detail)
                    }
                    .buttonStyle(.plain)
                    if route.id != routes.last?.id { Divider() }
                }
            }
        }
    }
}

// MARK: - Lists of screens

/// A line in a list of screens: its icon in its topic's colour, its name and what it is for. A hairline parts it from the
/// line above.
struct HubRow: View {
    let title: String
    let detail: String
    let symbol: String
    let topic: BudgetLiveTopic
    var opensOutside = false

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            BudgetLiveTopicIcon(systemImage: symbol, topic: topic)
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(RiverheadTheme.title)
                Text(detail)
                    .font(.footnote)
                    .foregroundStyle(RiverheadTheme.textBody)
            }
            .multilineTextAlignment(.leading)
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Image(systemName: opensOutside ? "arrow.up.right" : "chevron.right")
                .font(.caption.weight(.bold))
                .foregroundStyle(.muted)
                .padding(.top, 12)
                .accessibilityHidden(true)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
        .overlay(alignment: .top) {
            Rectangle()
                .fill(RiverheadTheme.softBorder)
                .frame(height: 1)
                .padding(.leading, 66)
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }
}

/// One of the app's own screens in such a list.
struct HubLink<Destination: View>: View {
    private let row: HubRow
    private let destination: () -> Destination

    init(_ title: String, _ detail: String, symbol: String, topic: BudgetLiveTopic, @ViewBuilder destination: @escaping () -> Destination) {
        row = HubRow(title: title, detail: detail, symbol: symbol, topic: topic)
        self.destination = destination
    }

    var body: some View {
        NavigationLink { destination() } label: { row }
            .buttonStyle(.plain)
    }
}

/// One of the website's pages in such a list, with the name, words and icon it has in the menu.
struct HubPage: View {
    private let route: BudgetLiveRoute
    private let topic: BudgetLiveTopic

    init(_ path: String) {
        route = BudgetLiveParityCatalog.route(at: path)
        topic = BudgetLiveParityCatalog.topic(of: path)
    }

    var body: some View {
        HubLink(route.title, route.detail, symbol: route.systemImage, topic: topic) { parityDestination(for: route) }
    }
}

/// A page of somebody else's website in such a list. It opens inside the app.
struct HubSite: View {
    let title: String
    let detail: String
    let symbol: String
    let address: String

    init(_ title: String, _ detail: String, symbol: String, address: String) {
        self.title = title
        self.detail = detail
        self.symbol = symbol
        self.address = address
    }

    var body: some View {
        if let url = URL(string: address) {
            HubLink(title, detail, symbol: symbol, topic: .help) { WebContentView(url: url, title: title) }
        }
    }
}

/// A headed card of such lines.
struct HubCard<Rows: View>: View {
    private let title: String
    private let detail: String?
    private let rows: Rows

    init(_ title: String, detail: String? = nil, @ViewBuilder rows: () -> Rows) {
        self.title = title
        self.detail = detail
        self.rows = rows()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            PageHeading(title, detail: detail)
            VStack(spacing: 0) { rows }
                .padding(.top, -1) // the first line's hairline falls outside the card
                .clipped()
                .riverheadCard(padding: 0)
        }
    }
}

/// The website's pages on a topic, under their headings, in one card.
struct TopicPagesCard: View {
    let topic: BudgetLiveTopic

    var body: some View {
        PageCard(title: topic.title, subtitle: topic.hint + ".") {
            ForEach(BudgetLiveParityCatalog.sections(in: topic)) { section in
                VStack(alignment: .leading, spacing: 0) {
                    Text(section.title)
                        .font(.subheadline.bold())
                        .foregroundStyle(topic.colors.ink)
                        .accessibilityAddTraits(.isHeader)
                        .padding(.bottom, 2)
                    ForEach(section.routes) { route in
                        NavigationLink {
                            parityDestination(for: route)
                        } label: {
                            PageLinkLabel(title: route.title)
                        }
                        .buttonStyle(.plain)
                        if route.id != section.routes.last?.id { Divider() }
                    }
                }
            }
        }
    }
}
