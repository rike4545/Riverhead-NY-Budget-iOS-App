//
//  AboutAppView.swift
//  Riverhead NY Budget App
//
//  What the app is, what it is not, and who it speaks for.
//

import SwiftUI

@MainActor
struct AboutAppView: View {
    var body: some View {
        PageScroll(
            "About this app",
            topic: .help,
            intro: "Riverhead’s Town budget, taxes, pay and Town Board votes, from public records, for residents to read, compare and share.",
            plain: PlainEnglish(
                "This is an **independent, unofficial** guide. The Town of Riverhead does not run, approve or endorse it, and neither does any official or department.",
                tips: [("The same pages as the website", "the app’s pages come from [Riverhead Budget Live](\(WebPage.site)/), and each important figure links to the record it came from.")]
            )
        ) {
            PageCard(title: "What it does") {
                point("Puts budget, tax, campaign-finance, contract, payroll and pension records into pages that are easier to read.")
                point("Links to the Town’s, the State’s and other public records, so you can check them yourself.")
                point("Helps you compare years and prepare a question for a meeting, a hearing or an election.")
            }
            PageCard(title: "What it does not do") {
                point("It does not replace any official notice or office of the Town of Riverhead.")
                point("It does not give legal, financial or emergency advice.")
                point("It does not change or control anything the Town, New York State or another site publishes.")
                point("It cannot guarantee that a record is accurate, complete or current, or that an agency would read it the same way.")
            }
            PageCard(title: "No campaign, no candidate") {
                words("This app is not endorsed by, financed by, affiliated with, or produced on behalf of any political campaign, candidate, political party, political action committee, or elected official. No candidate or campaign has paid for, directed, or approved any content in this app.")
            }
            SourceNote("Logos, names and website content belong to their owners. For anything official, rely on the agency that holds the record or the government office responsible.")
        }
    }

    private func words(_ text: String) -> some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(RiverheadTheme.textBody)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func point(_ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text("•").foregroundStyle(.muted).accessibilityHidden(true)
            words(text)
        }
    }
}

#Preview {
    NavigationStack { AboutAppView() }
}
