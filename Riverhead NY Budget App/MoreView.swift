//
//  MoreView.swift
//  Riverhead NY Budget App
//
//  The More tab: every topic on the website, the Town's own pages, news, help, and the app itself.
//

import SwiftUI

struct MoreView: View {
    var body: some View {
        PageScroll(
            "More",
            topic: .help,
            intro: "Every topic on Riverhead Budget Live, the Town’s own pages, local news, and help with this app."
        ) {
            HubCard("All topics") {
                ForEach(BudgetLiveTopic.allCases) { topic in
                    HubLink(topic.title, topic.hint + ".", symbol: topic.systemImage, topic: topic) { BudgetLiveTopicView(topic: topic) }
                }
                HubLink("Find a page", "Every page by name, in one list.", symbol: "square.grid.2x2.fill", topic: .help) { BudgetLiveParityView() }
            }
            HubCard("The Town’s website", detail: "Riverhead’s official pages, at townofriverheadny.gov.") {
                HubSite("Services", "Forms, resources and community programs.", symbol: "wrench.and.screwdriver.fill", address: Self.town + "/101/Services")
                HubSite("Pay or request online", "Pay a fee, ask for a record or report a concern.", symbol: "creditcard.fill", address: Self.town + "/164/Online-Payments-Services")
                HubSite("Departments", "Every office and district.", symbol: "building.2.fill", address: Self.town + "/31/Departments")
                HubSite("Government", "Boards, meetings and elected officials.", symbol: "building.columns.fill", address: Self.town + "/27/Government")
                HubSite("Committees", "Every committee, council and task force.", symbol: "person.3.fill", address: Self.town + "/240/Town-Hall-Committees")
                HubSite("Downtown Revitalization Committee", "Its agendas, minutes, members and mission.", symbol: "building.2.crop.circle.fill", address: Self.town + "/261/Downtown-Revitalization-Committee")
                HubSite("Financial reports", "Audits, annual reports and past budgets.", symbol: "chart.bar.doc.horizontal.fill", address: Self.town + "/206/Financial-Reports")
                HubSite("Receiver of Taxes", "When and how to pay a property-tax bill.", symbol: "doc.text.fill", address: Self.town + "/189/Receiver-of-Taxes")
                HubSite("Tax rates since 2013", "The yearly rate sheets, as PDFs.", symbol: "clock.arrow.circlepath", address: Self.town + "/Archive.aspx?AMID=37")
                HubSite("Quick links", "The Town’s own shortcuts.", symbol: "link", address: Self.town + "/159/Quick-Links")
            }
            HubCard("News and meetings") {
                HubSite("Town notices", "The Town’s own news and alerts.", symbol: "megaphone.fill", address: Self.town + "/CivicAlerts.asp?CID=1")
                HubSite("Town calendar", "Meetings and community events.", symbol: "calendar", address: Self.town + "/calendar.aspx")
                HubSite("Channel 22", "Live meetings and past ones on video.", symbol: "play.tv.fill", address: Self.town + "/462/Channel-22---Live-Streams-and-Video-Arch")
                HubSite("The Town on social media", "Its official accounts.", symbol: "person.2.fill", address: Self.town + "/246/Social-Media-Platforms-Live-Streams")
                HubSite("RiverheadLOCAL", "Daily news about Riverhead.", symbol: "newspaper.fill", address: "https://riverheadlocal.com/")
                HubSite("Riverhead News-Review", "Weekly local news.", symbol: "newspaper.fill", address: "https://riverheadnewsreview.timesreview.com/")
                HubLink("A lighter note", "Something funny.", symbol: "play.rectangle.on.rectangle.fill", topic: .help) { FunnySidenoteView() }
            }
            HubCard("Other public records") {
                HubSite("State Comptroller’s financial toolkit", "What the State publishes about local governments’ money.", symbol: "checkmark.shield.fill", address: "https://www.osc.ny.gov/local-government/financial-toolkit")
                HubSite("SeeThroughNY", "Public pay, pensions and contracts across the State.", symbol: "eye.fill", address: "https://www.seethroughny.net/")
            }
            HubCard("Help and contact") {
                HubLink("Contact Town Hall", "Addresses and phone numbers.", symbol: "phone.fill", topic: .help) { ContactView() }
                HubSite("Send feedback about the app", "Tell the developer what works and what doesn’t.", symbol: "square.and.pencil", address: "https://qualtricsxmm8q5gxrhq.qualtrics.com/jfe/form/SV_1TvkCrIKgaEYHPM")
                HubSite("Accessibility help", "Tell us if something in the app doesn’t work for you.", symbol: "accessibility", address: "https://rb98.xyz/index.html#support")
                HubLink("Privacy", "What this app keeps, and where.", symbol: "hand.raised.fill", topic: .help) { TrustPrivacyView() }
            }
            HubCard("This app") {
                HubLink("Settings", "Your home’s value, how the app looks, and its data.", symbol: "gearshape.fill", topic: .help) { SettingsView() }
                HubLink("Discounts and offers", "Referral links that help pay for the app.", symbol: "tag.fill", topic: .help) { OffersView() }
                HubLink("About this app", "Who makes it, and its version.", symbol: "info.circle.fill", topic: .help) { AboutAppView() }
            }
            if AdsManager.shared.privacyOptionsRequired {
                Button("Ad privacy choices") {
                    Task { await AdsManager.shared.presentPrivacyOptions() }
                }
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(RiverheadTheme.link)
                .frame(minHeight: 44)
            }
            SourceNote("An independent, unofficial project. Not endorsed or paid for by any campaign, candidate, party or PAC.")
        }
    }

    private static let town = "https://www.townofriverheadny.gov"
}

#Preview {
    NavigationStack { MoreView() }
        .environment(RBBudgetStore())
}
