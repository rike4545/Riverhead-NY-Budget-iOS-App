//
//  TrustPrivacyView.swift
//  Riverhead NY Budget App
//

import SwiftUI

/// What the app keeps, where, and what leaves the device.
struct TrustPrivacyView: View {
    var body: some View {
        PageScroll(
            "Privacy",
            topic: .help,
            intro: "What this app keeps, where it keeps it, and what leaves your device.",
            plain: PlainEnglish(
                "Your notes, saved scenarios and settings stay on this device. The app has no account to sign in to.",
                tips: [("Unofficial", "this is an independent guide, not a Town app. Check a deadline, a legal point or an important figure with the Town.")]
            )
        ) {
            PageCard(title: "What stays on your device") {
                fact("Notes and scenarios", "Meeting notes, saved tax scenarios, tracked projects and your settings are in the app’s own storage. Deleting the app deletes them.")
                fact("An AI key, if you add one", "Ask AI can use your own OpenAI key. It is kept in the iPhone’s Keychain.")
            }
            PageCard(title: "What leaves it") {
                fact("Questions to Ask AI", "Only if you have added a key: your question, and the budget figures it needs, go to OpenAI.")
                fact("Pages and records", "The app downloads newer copies of its pages and records from the Riverhead Budget Live website, and opens the Town’s own pages when you ask for them.")
                fact("Ads", "One small banner, from Google. The app asks first where the law requires it.")
            }
            PageCard(title: "Help and questions") {
                NavigationLink {
                    WebContentView(url: accessibilityHelpURL, title: "Accessibility help")
                } label: {
                    PageLinkLabel(title: "Accessibility help", detail: "Tell us if something doesn’t work for you.")
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func fact(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title).font(.subheadline.bold()).foregroundStyle(RiverheadTheme.title)
            Text(text).font(.subheadline).foregroundStyle(RiverheadTheme.textBody)
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }
}

#Preview {
    NavigationStack { TrustPrivacyView() }
}
