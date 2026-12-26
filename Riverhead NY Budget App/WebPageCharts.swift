//
//  WebPageCharts.swift
//  Riverhead NY Budget App
//
//  The website's charts, drawn from its page data (WebChart in WebPage.swift). The website lays its charts out in
//  percentages of the plot, so each is the same shape here: bars in rows, columns, lines, one bar in parts, bars to either
//  side of zero, and a box a year. VoiceOver reads a chart as its title and figures, and "Show the numbers" has them as a
//  table where the website does.
//

import SwiftUI

struct WebChartView: View {
    let chart: WebChart
    let context: WebPageContext

    @State private var showsNumbers = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                if !chart.title.isEmpty {
                    Text(chart.title)
                        .font(.headline)
                        .foregroundStyle(RiverheadTheme.title)
                        .accessibilityAddTraits(.isHeader)
                }
                if let lede = chart.lede {
                    Text(lede.words)
                        .font(.subheadline)
                        .foregroundStyle(RiverheadTheme.textBody)
                }
            }
            plot
            if let legend = chart.legend, !legend.isEmpty, chart.status == nil || legend.count > 1 {
                legendRows(legend)
            }
            if let key = chart.key {
                HStack(spacing: 7) {
                    keyMark
                    Text(key)
                }
                .font(.footnote)
                .foregroundStyle(.muted)
            }
            if let note = chart.note {
                Text(note)
                    .font(.footnote)
                    .foregroundStyle(.muted)
            }
            if let table = chart.table {
                numbers(table)
            }
            if let source = chart.source {
                Text(source.words)
                    .font(.footnote)
                    .foregroundStyle(.muted)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .tint(RiverheadTheme.link)
    }

    @ViewBuilder
    private var plot: some View {
        if let bars = chart.bars {
            WebBars(bars: bars)
        } else if let columns = chart.columns {
            WebColumns(title: chart.title, columns: columns, zero: chart.zero ?? 0, line: chart.line)
        } else if let lines = chart.lines {
            WebLines(title: chart.title, lines: lines, ticks: chart.ticks ?? [], labels: chart.labels ?? [])
        } else if let split = chart.split {
            WebSplit(rows: split, zero: chart.zero ?? 0)
        } else if let stack = chart.stack {
            WebStack(parts: stack)
        } else if let status = chart.status {
            WebYears(years: status)
        } else {
            // A drawing made for one page, such as a map.
            NavigationLink {
                WebContentView(url: context.route.url, title: context.route.title)
            } label: {
                PageLinkLabel(title: "See this drawing on the website", detail: "The live page opens here in the app.")
            }
            .buttonStyle(.plain)
        }
    }

    /// The mark that a chart's key explains: a dashed line across columns, or a tick on bars.
    @ViewBuilder
    private var keyMark: some View {
        if chart.line != nil {
            Path { $0.move(to: CGPoint(x: 0, y: 1)); $0.addLine(to: CGPoint(x: 18, y: 1)) }
                .stroke(RiverheadTheme.textSecondary, style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                .frame(width: 18, height: 2)
        } else {
            Rectangle().fill(.primary).frame(width: 2.5, height: 14)
        }
    }

    private func legendRows(_ legend: [WebChart.Key]) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            ForEach(legend.indices, id: \.self) { index in
                HStack(alignment: .firstTextBaseline, spacing: 7) {
                    Swatch(color: RiverheadTheme.Series.named(legend[index].color), isHatched: legend[index].hatched == true)
                        .frame(width: 11, height: 11)
                    Text(legend[index].label)
                }
                .font(.footnote)
                .foregroundStyle(RiverheadTheme.textBody)
            }
        }
    }

    private func numbers(_ table: WebTable) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Button {
                withMotionAnimation { showsNumbers.toggle() }
            } label: {
                HStack(spacing: 6) {
                    Text(showsNumbers ? "Hide the numbers" : "Show the numbers")
                    Image(systemName: "chevron.down")
                        .font(.caption2.weight(.bold))
                        .rotationEffect(.degrees(showsNumbers ? 180 : 0))
                        .accessibilityHidden(true)
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(RiverheadTheme.link)
                .frame(minHeight: 32)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            if showsNumbers { WebTableView(table: table) }
        }
    }
}

/// A chart's colour, or stripes of it for a count that is not final.
private struct Swatch: View {
    let color: Color
    var isHatched = false

    var body: some View {
        if isHatched {
            Canvas { canvas, size in
                canvas.fill(Path(CGRect(origin: .zero, size: size)), with: .color(color.opacity(0.25)))
                var stripes = Path()
                for x in stride(from: -size.height, through: size.width, by: 6) {
                    stripes.move(to: CGPoint(x: x, y: size.height))
                    stripes.addLine(to: CGPoint(x: x + size.height, y: 0))
                }
                canvas.stroke(stripes, with: .color(color), lineWidth: 2.5)
            }
            .clipShape(RoundedRectangle(cornerRadius: 3, style: .continuous))
        } else {
            RoundedRectangle(cornerRadius: 3, style: .continuous).fill(color)
        }
    }
}

// MARK: - Bars in rows

private struct WebBars: View {
    let bars: [WebChart.Bar]

    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            ForEach(bars.indices, id: \.self) { index in
                row(bars[index])
            }
        }
    }

    private func row(_ bar: WebChart.Bar) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline, spacing: 12) {
                Text(bar.label)
                    .fontWeight(bar.strong == true ? .bold : .semibold)
                Spacer(minLength: 0)
                Text(bar.value)
                    .fontWeight(.bold)
                    .monospacedDigit()
                    .multilineTextAlignment(.trailing)
            }
            .font(.subheadline)
            .foregroundStyle(.primary)
            GeometryReader { box in
                ZStack(alignment: .leading) {
                    RiverheadTheme.track
                    HStack(spacing: 0) {
                        ForEach(bar.parts.indices, id: \.self) { index in
                            Swatch(color: RiverheadTheme.Series.named(bar.parts[index].color), isHatched: bar.hatched == true)
                                .frame(width: box.size.width * bar.parts[index].width / 100)
                        }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 5, style: .continuous))
                if let mark = bar.mark {
                    Rectangle()
                        .fill(.primary)
                        .frame(width: 2.5, height: 18)
                        .position(x: box.size.width * mark / 100, y: 6)
                }
            }
            .frame(height: 12)
            .accessibilityHidden(true)
            if let note = bar.note {
                Text(note)
                    .font(.footnote)
                    .foregroundStyle(.muted)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Columns

private struct WebColumns: View {
    let title: String
    let columns: [WebChart.Column]
    let zero: Double
    let line: Double?

    private static let height: CGFloat = 200
    /// Room over the plot for the tallest column's figure.
    private static let above: CGFloat = 20

    var body: some View {
        VStack(spacing: 5) {
            GeometryReader { box in
                let step = box.size.width / CGFloat(max(columns.count, 1)), plot = box.size.height - Self.above
                ZStack(alignment: .topLeading) {
                    ForEach(columns.indices, id: \.self) { index in
                        let column = columns[index]
                        let height = max(1, plot * column.height / 100), top = Self.above + plot * (1 - (column.from + column.height) / 100)
                        let middle = step * (CGFloat(index) + 0.5)
                        Swatch(color: RiverheadTheme.Series.named(column.color), isHatched: column.hatched == true)
                            .frame(width: min(step * 0.66, 46), height: height)
                            .position(x: middle, y: top + height / 2)
                        if showsValue(index, in: step) {
                            Text(column.value)
                                .font(.caption2.weight(column.strong == true ? .bold : .semibold))
                                .monospacedDigit()
                                .foregroundStyle(.primary)
                                .fixedSize()
                                .position(x: min(max(middle, half(column.value)), box.size.width - half(column.value)), y: top - 8)
                        }
                    }
                    Rectangle()
                        .fill(RiverheadTheme.textSecondary)
                        .frame(width: box.size.width, height: 1)
                        .position(x: box.size.width / 2, y: Self.above + plot * (1 - zero / 100))
                    if let line {
                        Path { path in
                            let y = Self.above + plot * (1 - line / 100)
                            path.move(to: CGPoint(x: 0, y: y))
                            path.addLine(to: CGPoint(x: box.size.width, y: y))
                        }
                        .stroke(RiverheadTheme.textSecondary, style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                    }
                }
            }
            .frame(height: Self.height)
            HStack(alignment: .top, spacing: 0) {
                ForEach(columns.indices, id: \.self) { index in
                    VStack(spacing: 1) {
                        if (columns.count - 1 - index) % labelStep == 0 {
                            Text(columns[index].label)
                                .fixedSize(horizontal: labelStep > 1, vertical: true)
                            if let sub = columns[index].sub { Text(sub) }
                        }
                    }
                    .font(.caption2)
                    .foregroundStyle(.muted)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(columns.map { [$0.label, $0.sub].compactMap { $0 }.joined(separator: ", ") + ": " + $0.value }.joined(separator: "; "))
    }

    private func half(_ text: String) -> CGFloat { CGFloat(text.count) * 3.3 }

    /// Every how many columns has its label, counting back from the newest: what a chart 300 points wide has room for.
    private var labelStep: Int {
        let longest = columns.map { $0.label.split(separator: " ").map(\.count).max() ?? 0 }.max() ?? 0
        return max(1, Int((Double(longest) * 6.4 + 4) * Double(columns.count) / 310))
    }

    /// The newest, the tallest and the ones the website stresses keep their figures when there is no room for all.
    private func showsValue(_ index: Int, in step: CGFloat) -> Bool {
        let longest = columns.map(\.value.count).max() ?? 0
        if CGFloat(longest) * 6.4 + 3 <= step { return true }
        let tallest = columns.indices.max { columns[$0].from + columns[$0].height < columns[$1].from + columns[$1].height }
        return index == columns.count - 1 || index == tallest || columns[index].strong == true
    }
}

// MARK: - Lines

private struct WebLines: View {
    let title: String
    let lines: [WebChart.Line]
    let ticks: [WebChart.Mark]
    let labels: [WebChart.Mark]

    private static let height: CGFloat = 200
    /// Room for the ticks' figures on the left, and for the last point's on the right.
    private var left: CGFloat { CGFloat(ticks.map(\.label.count).max() ?? 0) * 6.2 + 8 }
    private var right: CGFloat { CGFloat(lines.compactMap { $0.ends?.count }.max() ?? 0) * 6.8 + 10 }

    var body: some View {
        VStack(spacing: 4) {
            GeometryReader { box in
                let area = CGRect(x: left, y: 8, width: max(1, box.size.width - left - right), height: box.size.height - 16)
                ZStack(alignment: .topLeading) {
                    ForEach(ticks.indices, id: \.self) { index in
                        let y = area.maxY - area.height * ticks[index].at / 100
                        Rectangle()
                            .fill(RiverheadTheme.track)
                            .frame(width: area.width, height: 1)
                            .position(x: area.midX, y: y)
                        Text(ticks[index].label)
                            .font(.caption2)
                            .foregroundStyle(.muted)
                            .frame(width: left - 6, alignment: .trailing)
                            .position(x: (left - 6) / 2, y: y)
                    }
                    ForEach(lines.indices, id: \.self) { index in
                        drawn(lines[index], in: area)
                    }
                }
            }
            .frame(height: Self.height)
            GeometryReader { box in
                let width = max(1, box.size.width - left - right)
                ForEach(shownLabels, id: \.self) { index in
                    Text(labels[index].label)
                        .font(.caption2)
                        .foregroundStyle(.muted)
                        .fixedSize()
                        .position(x: left + width * labels[index].at / 100, y: 7)
                }
            }
            .frame(height: 15)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(lines.map { [$0.label, $0.ends].compactMap { $0 }.joined(separator: ": ") }.joined(separator: "; "))
    }

    @ViewBuilder
    private func drawn(_ line: WebChart.Line, in area: CGRect) -> some View {
        let color = RiverheadTheme.Series.named(line.color)
        let points = line.points.filter { $0.count == 2 }.map { CGPoint(x: area.minX + area.width * $0[0] / 100, y: area.maxY - area.height * $0[1] / 100) }
        if line.area == true, let first = points.first, let last = points.last {
            Path { path in
                path.addLines(points)
                path.addLine(to: CGPoint(x: last.x, y: area.maxY))
                path.addLine(to: CGPoint(x: first.x, y: area.maxY))
            }
            .fill(color.opacity(0.14))
        }
        Path { $0.addLines(points) }
            .stroke(color, style: StrokeStyle(lineWidth: 2.25, lineCap: .round, lineJoin: .round))
        if points.count <= 14 {
            ForEach(points.indices, id: \.self) { index in
                Circle().fill(color).frame(width: 6, height: 6).position(points[index])
            }
        }
        if let ends = line.ends, let last = points.last {
            Text(ends)
                .font(.caption2.weight(.bold))
                .monospacedDigit()
                .foregroundStyle(.primary)
                .fixedSize()
                .position(x: last.x + right / 2 + 2, y: min(max(last.y, 8), area.maxY))
        }
    }

    /// The labels there is room for, counting back from the newest.
    private var shownLabels: [Int] {
        let longest = labels.map(\.label.count).max() ?? 0
        let step = max(1, Int((Double(longest) * 6.4 + 8) * Double(labels.count) / 290))
        return labels.indices.filter { (labels.count - 1 - $0) % step == 0 }
    }
}

// MARK: - Either side of zero

private struct WebSplit: View {
    let rows: [WebChart.Split]
    let zero: Double

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            ForEach(rows.indices, id: \.self) { index in
                let row = rows[index]
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        Text(row.label).fontWeight(.semibold)
                        Spacer(minLength: 0)
                        Text(row.value).fontWeight(.bold).monospacedDigit()
                    }
                    .font(.subheadline)
                    .foregroundStyle(.primary)
                    GeometryReader { box in
                        Swatch(color: RiverheadTheme.Series.named(row.color))
                            .frame(width: max(2, box.size.width * row.width / 100), height: 10)
                            .offset(x: box.size.width * row.from / 100)
                        Rectangle()
                            .fill(RiverheadTheme.textSecondary)
                            .frame(width: 1, height: 14)
                            .offset(x: box.size.width * zero / 100, y: -2)
                    }
                    .frame(height: 10)
                    .accessibilityHidden(true)
                }
                .accessibilityElement(children: .combine)
            }
        }
    }
}

// MARK: - One bar in parts

private struct WebStack: View {
    let parts: [WebChart.Share]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            GeometryReader { box in
                HStack(spacing: 2) {
                    ForEach(parts.indices, id: \.self) { index in
                        RiverheadTheme.Series.named(parts[index].color)
                            .frame(width: max(1, (box.size.width - 2 * CGFloat(parts.count - 1)) * parts[index].share / 100))
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
            }
            .frame(height: 26)
            .accessibilityHidden(true)
            ForEach(parts.indices, id: \.self) { index in
                let part = parts[index]
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Swatch(color: RiverheadTheme.Series.named(part.color)).frame(width: 11, height: 11)
                    VStack(alignment: .leading, spacing: 1) {
                        Text(part.label).foregroundStyle(.primary)
                        if let note = part.note {
                            Text(note).font(.footnote).foregroundStyle(.muted)
                        }
                    }
                    Spacer(minLength: 6)
                    VStack(alignment: .trailing, spacing: 1) {
                        Text(part.text).fontWeight(.bold)
                        Text(part.value).font(.footnote).foregroundStyle(.muted)
                    }
                    .monospacedDigit()
                }
                .font(.subheadline)
                .accessibilityElement(children: .combine)
            }
        }
    }
}

// MARK: - A box a year

private struct WebYears: View {
    let years: [WebChart.Status]

    var body: some View {
        LazyVGrid(columns: [GridItem(.adaptive(minimum: 54), spacing: 6)], spacing: 6) {
            ForEach(years.indices, id: \.self) { index in
                let year = years[index], color = RiverheadTheme.Series.named(year.color)
                VStack(spacing: 2) {
                    Text(year.mark).font(.subheadline.weight(.heavy)).foregroundStyle(color)
                    Text(year.label).font(.footnote.weight(.bold)).foregroundStyle(.primary)
                }
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(color.opacity(0.09), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(color, lineWidth: 1))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(year.label): \(year.meaning)")
            }
        }
    }
}
