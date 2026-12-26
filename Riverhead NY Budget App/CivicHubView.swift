//
//  CivicHubView.swift
//  Riverhead NY Budget App
//
//  The Civic tab: what the Town Board did last and does next, who is in office, the website's pages on the Board and on
//  elections, and what a resident needs to take part.
//

import SwiftUI

struct CivicHubView: View {
    var body: some View {
        PageScroll(
            "The Town Board and you",
            topic: .board,
            intro: "What the Board decided last, when it meets next, who is in office, and how to have your say."
        ) {
            HomeTownHallCard()
            OfficeHoldersCard()
            HubCard("Take part") {
                HubLink("Meeting notes", "Write down your questions before a meeting, then share them or keep them on this device.", symbol: "square.and.pencil", topic: .board) { MeetingNotesView() }
                HubPage("/open-meetings/")
                HubPage("/know-your-rights/")
                HubPage("/records/")
                HubPage("/resolution-builder/")
                HubPage("/run-for-office/")
            }
            TopicPagesCard(topic: .board)
            TopicPagesCard(topic: .elections)
            HubCard("Town Hall") {
                HubLink("Departments", "Find the right office and its phone number.", symbol: "building.2.fill", topic: .board) { DepartmentsView() }
                HubLink("Committees", "Who sits on the Town’s boards and committees, read from the Town’s website.", symbol: "person.3.fill", topic: .board) { RiverheadCommitteesView() }
                HubLink("Channel 22", "Town meetings and shows.", symbol: "play.tv.fill", topic: .board) { Channel22View() }
                HubLink("News and events", "Hearings, meetings and notices.", symbol: "calendar", topic: .board) { NewsAndEventsView() }
            }
        }
    }
}

/// Everyone who holds a Town-wide elected office, with their terms, from office-terms.json.
private struct OfficeHoldersCard: View {
    private let file = OfficeTerms.bundled

    var body: some View {
        let holders = file.inOffice()
        if !holders.isEmpty {
            PageCard(title: "Who is in office", subtitle: "Every elected Town office, and when each term ends.") {
                VStack(alignment: .leading, spacing: 10) {
                    ForEach(holders, id: \.self) { term in
                        if term != holders.first { Divider() }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(term.name)
                                .font(.subheadline.bold())
                                .foregroundStyle(RiverheadTheme.title)
                            Text([file.offices[term.office]?.title, file.endsLine(term.name)].compactMap { $0 }.joined(separator: ". "))
                                .font(.footnote)
                                .foregroundStyle(RiverheadTheme.textBody)
                        }
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityElement(children: .combine)
                    }
                }
                SourceNote("Checked \(homeLongDate(file.checked)). [Everyone who has held these offices](\(WebPage.site)/town-history/), and [how often each Board member attended](\(WebPage.site)/board-attendance/).")
            }
        }
    }
}

#Preview {
    NavigationStack { CivicHubView() }
}
