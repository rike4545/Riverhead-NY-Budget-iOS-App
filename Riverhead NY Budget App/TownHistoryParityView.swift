//
//  TownHistoryParityView.swift
//  Riverhead NY Budget App
//
//  Native parity for Riverhead Budget Live's /town-history/ route.
//
//  Who is in office now comes from the shared terms file (OfficeTerms.swift).
//  Who served before is fetched from the web app's published town-history.json
//  rather than restated in Swift, so neither can drift from the web page.
//

import SwiftUI

struct TownHistoryParityDocument: Decodable, Sendable {
    let title: String
    let asOf: String
    let intro: String
    let scopeNote: String
    let supervisors: [Officeholder]
    let councilMembers: [Officeholder]

    struct Officeholder: Decodable, Sendable {
        let name: String
        /// Null in the published data for at least one supervisor whose party
        /// registration could not be sourced. Absent party is not "independent".
        let party: String?
        let termStart: String
        /// The day after the last day in office. Null means still serving. Four
        /// council members and one supervisor carry no end date, so this must
        /// not be required.
        let termEnd: String?
        let note: String
        let sources: [String]

        var isServing: Bool { termEnd == nil }
    }
}

enum TownHistoryParityClient {
    static let dataURL = URL(string: "https://rike4545.github.io/Riverhead-NY-Budget-Web-App/data/town-history.json")!
    static let livePageURL = URL(string: "https://rike4545.github.io/Riverhead-NY-Budget-Web-App/town-history/")!

    static func load() async throws -> TownHistoryParityDocument {
        var request = URLRequest(url: dataURL)
        request.cachePolicy = .returnCacheDataElseLoad
        request.timeoutInterval = 20

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse,
              (200..<300).contains(http.statusCode) else {
            throw URLError(.badServerResponse)
        }
        return try JSONDecoder().decode(TownHistoryParityDocument.self, from: data)
    }
}

enum TownHistoryFormatting {
    /// "January 2004 to December 2009", or "Since January 2026" for someone still
    /// serving, as the website words it. The month comes from the text rather
    /// than a parsed Date: running a January 1 boundary through a time zone is
    /// how "today" ended up computed in UTC elsewhere in this app.
    static func term(start: String, end: String?) -> String {
        guard let end else { return "Since \(homeMonthYear(start))" }
        return "\(homeMonthYear(start)) to \(homeMonthYear(dayBefore(end)))"
    }

    /// The month someone last served in. The file stores the day after a last
    /// day in office, so a term that ran through 2009 ends "2010-01-01" there.
    private static func dayBefore(_ iso: String) -> String {
        let parts = iso.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3, parts[2] == 1 else { return iso }
        return parts[1] == 1 ? "\(parts[0] - 1)-12" : "\(parts[0])-\(parts[1] - 1)"
    }
}

@MainActor
struct NativeTownHistoryParityView: View {
    @State private var document: TownHistoryParityDocument?
    @State private var loadFailed = false

    var body: some View {
        Group {
            if let document {
                content(document)
            } else if loadFailed {
                WebContentView(url: TownHistoryParityClient.livePageURL, title: "Town History")
            } else {
                ProgressView("Loading the sourced roster…")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .navigationTitle("Town History")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            guard document == nil, !loadFailed else { return }
            do {
                document = try await TownHistoryParityClient.load()
            } catch {
                loadFailed = true
            }
        }
    }

    @ViewBuilder
    private func content(_ data: TownHistoryParityDocument) -> some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                inOfficeNow

                VStack(alignment: .leading, spacing: 8) {
                    Text(data.title).font(.headline)
                    Text(data.asOf)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.muted)
                    Text(data.intro)
                        .font(.subheadline)
                        .foregroundStyle(.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .historyCard()

                // The scope note is the honest part of this page: it says what
                // the roster does not cover. Keeping it prominent rather than
                // burying it matches how the rest of the app treats provenance.
                VStack(alignment: .leading, spacing: 6) {
                    Label("What this roster does and does not cover", systemImage: "info.circle")
                        .font(.subheadline.weight(.semibold))
                    Text(data.scopeNote)
                        .font(.caption)
                        .foregroundStyle(.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .historyCard()

                roster("Supervisors", data.supervisors)
                roster("Council members", data.councilMembers)
            }
            .padding(16)
        }
    }

    /// Every elected official in office today, with the term and the next election.
    @ViewBuilder
    private var inOfficeNow: some View {
        let terms = OfficeTerms.bundled
        let officials = terms.inOffice()
        if !officials.isEmpty {
            VStack(alignment: .leading, spacing: 12) {
                Text("In office now").font(.headline).accessibilityAddTraits(.isHeader)
                Text("Riverhead elects \(terms.offices.values.reduce(0) { $0 + $1.seats }) officials. A term starts on January 1 after the election and ends on December 31.")
                    .font(.subheadline)
                    .foregroundStyle(.muted)
                    .fixedSize(horizontal: false, vertical: true)

                ForEach(officials, id: \.self) { term in
                    Divider()
                    officialRow(term, next: terms.next(after: term), title: terms.title(term))
                }
            }
            .historyCard()
        }
    }

    private func officialRow(_ term: OfficeTerm, next: OfficeTerm?, title: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(term.name)
                .font(.subheadline.weight(.semibold))
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.muted)
            Text("\(homeLongDate(term.starts)) to \(homeLongDate(term.ends))")
                .font(.caption)
            if let next {
                Text("Then \(homeLongDate(next.starts)) to \(homeLongDate(next.ends))" + (next.unofficial == true ? ", on a count the County still marks unofficial" : ""))
                    .font(.caption)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Text("Next on the ballot: \(homeLongDate((next ?? term).ballotDay))")
                .font(.caption)
                .foregroundStyle(.muted)
        }
        .accessibilityElement(children: .combine)
    }

    private func roster(_ title: String, _ people: [TownHistoryParityDocument.Officeholder]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title).font(.headline).accessibilityAddTraits(.isHeader)

            // Keyed by position: two officeholders can share a name across
            // different terms, and the Sewer Rents collision showed what keying
            // a ForEach on a data field costs when that field repeats.
            ForEach(Array(people.enumerated()), id: \.offset) { index, person in
                if index > 0 { Divider() }
                officeholderRow(person)
            }
        }
        .historyCard()
    }

    private func officeholderRow(_ person: TownHistoryParityDocument.Officeholder) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(person.name)
                    .font(.subheadline.weight(.semibold))
                if let party = person.party {
                    Text(party)
                        .font(.caption2.weight(.bold))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(Color.secondary.opacity(0.16), in: Capsule())
                }
                Spacer(minLength: 6)
                Text(TownHistoryFormatting.term(start: person.termStart, end: person.termEnd))
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(person.isServing ? Color.accentColor : .muted)
                    .monospacedDigit()
            }

            Text(person.note)
                .font(.caption)
                .foregroundStyle(.muted)
                .fixedSize(horizontal: false, vertical: true)

            ForEach(Array(person.sources.enumerated()), id: \.offset) { _, source in
                Text(source)
                    .font(.caption2)
                    .foregroundStyle(.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(person.name), \(person.party ?? "party not sourced"), \(TownHistoryFormatting.term(start: person.termStart, end: person.termEnd))")
    }
}

private extension View {
    func historyCard() -> some View {
        // Delegates to the shared card so every screen in the app matches.
        riverheadCard()
    }
}
