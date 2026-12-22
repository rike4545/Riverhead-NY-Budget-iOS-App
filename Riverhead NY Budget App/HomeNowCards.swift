//
//  HomeNowCards.swift
//  Riverhead NY Budget App
//
//  The two cards that open the website's home page, "Your Town tax in 2027" and
//  "Latest from Town Hall", built from the data files the website reads:
//  budget-stages.json and the 2026 assessment roll (BudgetHistory/), and the
//  meetings index and schedule (MeetingsData/). The daily sync copies each one
//  from the web repo (shared-data/manifest.json), so the app and the site give a
//  resident the same figures.
//

import SwiftUI

// MARK: - The typical home

/// Town-wide totals from the 2026 assessment rolls: the website's
/// web/public/data/assessment-roll-2026.json. Only the two figures the typical
/// home is taken from are decoded.
struct AssessmentRollSummary: Decodable, Sendable {
    struct Roll: Decodable, Sendable {
        /// The percent of market value the roll assesses at: 7.73 on the 2026 final roll.
        let uniformPercent: Double?
    }

    struct Homes: Decodable, Sendable {
        let count: Int
        /// The median market value of a one-family home, in dollars.
        let median: Double
    }

    let finalRoll: Roll
    let oneFamilyHomes: Homes

    enum CodingKeys: String, CodingKey {
        case finalRoll = "final"
        case oneFamilyHomes
    }

    /// The roll year in the bundled file's name.
    static let rollYear = 2026

    /// The bundled file, decoded once. Nil only if the bundle lacks it or it no longer decodes.
    static let bundled: AssessmentRollSummary? = {
        let name = "assessment-roll-\(AssessmentRollSummary.rollYear)"
        guard let url = Bundle.main.url(forResource: name, withExtension: "json", subdirectory: "BudgetHistory")
                ?? Bundle.main.url(forResource: name, withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(AssessmentRollSummary.self, from: data)
    }()
}

/// A typical home's Town tax at the newest adopted budget's town-wide rates and at
/// the adopted rates of the year before, each from that year's own book in
/// budget-stages.json. For 2027 against 2026 these are 72.487 and 71.598 per
/// $1,000, the rates the website uses.
struct TypicalTownTax: Sendable {
    let year: Int
    let priorYear: Int
    let market: Double
    let assessed: Double
    let tax: Double
    let priorTax: Double
    let generalFund: Double
    let highway: Double
    let streetLighting: Double

    var change: Double { tax - priorTax }

    /// The median one-family market value at the roll's uniform percentage,
    /// rounded to $100, as the website takes it (web/lib/town-tax.ts).
    static func typicalAssessed(median: Double, uniformPercent: Double?) -> Double? {
        guard let uniformPercent, uniformPercent > 0, median > 0 else { return nil }
        return (median * (uniformPercent / 100) / 100).rounded(.toNearestOrAwayFromZero) * 100
    }

    static func make(
        year: Int,
        current: BudgetStageTownWide,
        prior: BudgetStageTownWide,
        median: Double,
        uniformPercent: Double?
    ) -> TypicalTownTax? {
        guard let assessed = typicalAssessed(median: median, uniformPercent: uniformPercent),
              let generalFund = current.fundRates?["A01"]?.rate,
              let highway = current.fundRates?["DA1"]?.rate,
              let streetLighting = current.fundRates?["SL1"]?.rate else { return nil }
        let thousands = assessed / 1_000
        return TypicalTownTax(
            year: year,
            priorYear: year - 1,
            market: median,
            assessed: assessed,
            tax: thousands * current.rate,
            priorTax: thousands * prior.rate,
            generalFund: thousands * generalFund,
            highway: thousands * highway,
            streetLighting: thousands * streetLighting
        )
    }

    /// From the bundled budget stages and assessment roll; nil if either is missing.
    static var bundled: TypicalTownTax? {
        guard let year = BudgetStages.currentYear,
              let current = BudgetStages.doc(year, .adopted)?.townWide,
              let prior = BudgetStages.doc(year - 1, .adopted)?.townWide,
              let roll = AssessmentRollSummary.bundled else { return nil }
        return make(
            year: year,
            current: current,
            prior: prior,
            median: roll.oneFamilyHomes.median,
            uniformPercent: roll.finalRoll.uniformPercent
        )
    }

    /// "Up $41 (1.2%) from 2026, or about $280 a month.", worded as the website words it.
    var changeLine: String {
        let direction = change >= 0 ? "Up" : "Down"
        let percent = priorTax > 0 ? " (\(String(format: "%.1f", abs(change) / priorTax * 100))%)" : ""
        return "\(direction) \(homeDollars(abs(change)))\(percent) from \(priorYear), or about \(homeDollars(tax / 12)) a month."
    }
}

/// Whole dollars, as the website prints them.
func homeDollars(_ value: Double) -> String {
    value.formatted(.currency(code: "USD").precision(.fractionLength(0)))
}

// MARK: - Town Hall wording

enum TownHallText {
    /// What the vote record says, in words: "58 resolutions, all adopted unanimously".
    static func voteSummary(total: Int, unanimous: Int, contested: Int, failed: Int, tabled: Int) -> String {
        let count = "\(total) resolution\(total == 1 ? "" : "s")"
        if total > 0 && unanimous == total { return "\(count), all adopted unanimously" }
        var parts: [String] = []
        if unanimous > 0 { parts.append("\(unanimous) unanimous") }
        if contested > 0 { parts.append("\(contested) split") }
        if failed > 0 { parts.append("\(failed) failed") }
        if tabled > 0 { parts.append("\(tabled) tabled") }
        return parts.isEmpty ? count : "\(count): \(parts.joined(separator: ", "))"
    }

    /// "The December 15, 2026 regular meeting: 58 resolutions, all adopted unanimously."
    static func latestLine(_ meeting: MeetingSummary) -> String {
        let lead = "The \(meeting.date) \(meeting.type.lowercased()):"
        guard meeting.voteSource == "minutes" else {
            return "\(lead) its votes are not in the published minutes yet."
        }
        let summary = voteSummary(
            total: meeting.total,
            unanimous: meeting.unanimous,
            contested: meeting.contested,
            failed: meeting.failed,
            tabled: meeting.tabled
        )
        return "\(lead) \(summary)."
    }

    /// The next Board meeting as the home card shows it. `posted` is a meeting
    /// the Town has posted, with its time, which the votes screen's Coming up
    /// card lists. Otherwise it is a date on the Board's adopted calendar alone:
    /// the votes screen does not list it and it has no agenda yet, so the card
    /// points to the Town's schedule instead.
    struct NextMeeting: Sendable {
        let text: String
        let posted: Bool
    }

    /// The next meeting from today in Riverhead, or nil when no date lies ahead.
    static func nextMeeting(in schedule: MeetingSchedule?, todayKey: String) -> NextMeeting? {
        if let event = RBMeetingsData.upcomingMeetings(in: schedule).first {
            return NextMeeting(text: RBMeetingsData.formatMeeting(event.startDateTime), posted: true)
        }
        guard let day = (schedule?.officialScheduleDates ?? []).filter({ $0 >= todayKey }).sorted().first else {
            return nil
        }
        return NextMeeting(text: RBMeetingsData.formatMeeting(day), posted: false)
    }

    /// "Tuesday, January 5, 2027, on the Board's calendar. No agenda is posted yet."
    static func calendarOnlyLine(_ next: NextMeeting) -> String {
        "\(next.text), on the Board's calendar. No agenda is posted yet."
    }

    /// "The Town's published schedule lists no meeting after December 15, 2026 yet."
    static func noMeetingLine(_ schedule: MeetingSchedule?) -> String {
        let last = (schedule?.officialScheduleDates ?? []).sorted().last.map(homeLongDate) ?? "the last one"
        return "The Town's published schedule lists no meeting after \(last) yet."
    }
}

private let homeMonthNames = [
    "January", "February", "March", "April", "May", "June",
    "July", "August", "September", "October", "November", "December"
]

/// "2026-12-15" -> "December 15, 2026".
func homeLongDate(_ iso: String) -> String {
    let parts = iso.split(separator: "-")
    guard parts.count == 3,
          let year = Int(parts[0]),
          let month = Int(parts[1]),
          let day = Int(parts[2]),
          (1...12).contains(month) else { return iso }
    return "\(homeMonthNames[month - 1]) \(day), \(year)"
}

/// Today's date in Riverhead, "yyyy-MM-dd", so a meeting is not treated as past
/// because it is already tomorrow in UTC.
func riverheadTodayKey(_ now: Date = Date()) -> String {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "America/New_York") ?? .current
    let c = calendar.dateComponents([.year, .month, .day], from: now)
    return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
}

// MARK: - Cards

/// "Your Town tax in 2027": the typical home's Town tax, the change from the year
/// before and where it goes. The whole card opens the full estimator.
@MainActor
struct HomeTownTaxCard: View {
    @Environment(\.colorScheme) private var scheme
    let estimate: TypicalTownTax

    // The website's series colours (site.css --rbl-series-blue, -teal, -indigo),
    // with their dark-mode values. Each fund is named beside its swatch, so colour
    // is never the only way to tell them apart.
    private var blue: Color {
        scheme == .dark ? Color(red: 0.463, green: 0.718, blue: 0.949) : Color(red: 0.180, green: 0.435, blue: 0.718)
    }
    private var teal: Color {
        scheme == .dark ? Color(red: 0.357, green: 0.827, blue: 0.769) : Color(red: 0.063, green: 0.569, blue: 0.518)
    }
    private var indigo: Color {
        scheme == .dark ? Color(red: 0.710, green: 0.627, blue: 0.961) : Color(red: 0.506, green: 0.345, blue: 0.800)
    }

    var body: some View {
        let title = "Your Town tax in \(estimate.year)"
        let headline = "\(homeDollars(estimate.tax)) for a typical home"
        let note = "A typical home is the median one-family home on the Town's \(AssessmentRollSummary.rollYear) final assessment roll: "
            + "\(homeDollars(estimate.market)) market value, assessed at \(homeDollars(estimate.assessed)). "
            + "Town taxes only, at the adopted \(estimate.year) rate. School, county, fire and library taxes are separate lines on your bill. "
            + "An estimate, not a bill."

        NavigationLink {
            NativeTaxBillParityView()
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                Text(title)
                    .font(.headline)
                    .foregroundStyle(.primary)

                Text(headline)
                    .font(.title2.weight(.bold))
                    .foregroundStyle(.primary)
                    .monospacedDigit()
                    .fixedSize(horizontal: false, vertical: true)

                Text(estimate.changeLine)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                Text("Where it goes")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.top, 4)

                splitBar

                fundRow("General Fund", estimate.generalFund, color: blue)
                fundRow("Highway Fund", estimate.highway, color: teal)
                fundRow("Street Lighting", estimate.streetLighting, color: indigo)

                Text(note)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)

                HStack(spacing: 4) {
                    Text("Estimate your own home")
                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.bold))
                        .accessibilityHidden(true)
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(RiverheadTheme.accent)
                .padding(.top, 2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .riverheadCard()
        }
        .buttonStyle(.plain)
    }

    /// The three funds' shares of the bill, side by side with 2pt gaps. Drawn
    /// only: the rows below name each fund and its amount.
    private var splitBar: some View {
        let all: [(amount: Double, color: Color)] = [
            (amount: estimate.generalFund, color: blue),
            (amount: estimate.highway, color: teal),
            (amount: estimate.streetLighting, color: indigo)
        ]
        let parts = all.filter { $0.amount > 0 }
        let total = parts.reduce(0.0) { $0 + $1.amount }

        return GeometryReader { geo in
            let usable = max(geo.size.width - CGFloat(max(parts.count - 1, 0)) * 2, 0)
            HStack(spacing: 2) {
                ForEach(Array(parts.enumerated()), id: \.offset) { _, part in
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(part.color)
                        .frame(width: total > 0 ? usable * CGFloat(part.amount / total) : 0)
                }
            }
        }
        .frame(height: 12)
        .accessibilityHidden(true)
    }

    private func fundRow(_ name: String, _ amount: Double, color: Color) -> some View {
        HStack(spacing: 8) {
            RoundedRectangle(cornerRadius: 2, style: .continuous)
                .fill(color)
                .frame(width: 10, height: 10)
                .accessibilityHidden(true)
            Text(name)
                .font(.subheadline)
                .foregroundStyle(.primary)
            Spacer(minLength: 8)
            Text(homeDollars(amount))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .monospacedDigit()
        }
        .accessibilityElement(children: .combine)
    }
}

/// "Latest from Town Hall": the newest meeting whose votes are on record and the
/// next meeting on the Board's calendar. Shows the bundled copy at once, then the
/// web app's published copy when the network allows, as the meetings screen does.
@MainActor
struct HomeTownHallCard: View {
    @Environment(\.openURL) private var openURL
    @State private var index: MeetingsIndex? = RBMeetingsData.index
    @State private var schedule: MeetingSchedule? = RBMeetingsData.schedule

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Latest from Town Hall")
                .font(.headline)
                .foregroundStyle(.primary)

            if let latest = index?.meetings.first {
                subheading("Latest votes on record")
                Text(TownHallText.latestLine(latest))
                    .font(.subheadline)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                NavigationLink {
                    MeetingDetailView(slug: latest.slug, date: latest.date)
                } label: {
                    linkLabel(latest.voteSource == "minutes" ? "See the votes" : "See the meeting", systemImage: "chevron.right")
                }
                .buttonStyle(.plain)
            }

            subheading("Next Board meeting")
            let next = TownHallText.nextMeeting(in: schedule, todayKey: riverheadTodayKey())
            if let next, next.posted {
                Text(next.text + ".")
                    .font(.subheadline)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                NavigationLink {
                    TownBoardVotesView()
                } label: {
                    linkLabel("Agenda and timeline", systemImage: "chevron.right")
                }
                .buttonStyle(.plain)
            } else {
                Text(next.map(TownHallText.calendarOnlyLine) ?? TownHallText.noMeetingLine(schedule))
                    .font(.subheadline)
                    .foregroundStyle(.primary)
                    .fixedSize(horizontal: false, vertical: true)
                if let url = schedule?.scheduleSource?.link {
                    Button {
                        openURL(url)
                    } label: {
                        linkLabel("The Town's meeting schedule", systemImage: "arrow.up.right")
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .riverheadCard()
        .task { await refresh() }
    }

    private func subheading(_ text: String) -> some View {
        Text(text)
            .font(.footnote.weight(.semibold))
            .foregroundStyle(.secondary)
            .padding(.top, 4)
    }

    private func linkLabel(_ text: String, systemImage: String) -> some View {
        HStack(spacing: 4) {
            Text(text)
            Image(systemName: systemImage)
                .font(.caption.weight(.bold))
                .accessibilityHidden(true)
        }
        .font(.subheadline.weight(.semibold))
        .foregroundStyle(RiverheadTheme.accent)
        .frame(minHeight: 44)
        .contentShape(Rectangle())
    }

    /// Prefers the web app's published copies, keeping what is on screen when
    /// neither can be fetched.
    private func refresh() async {
        async let refreshedIndex = RBMeetingsData.currentIndex()
        async let refreshedSchedule = RBMeetingsData.currentSchedule()
        let (resolvedIndex, resolvedSchedule) = await (refreshedIndex, refreshedSchedule)
        if let resolvedIndex { index = resolvedIndex }
        if let resolvedSchedule { schedule = resolvedSchedule }
    }
}
