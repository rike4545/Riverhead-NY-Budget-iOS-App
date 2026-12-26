//
//  SettingsView.swift
//  Riverhead NY Budget App
//
//  How the app looks, what it does with data, and its version.
//

import SwiftUI

@MainActor
struct SettingsView: View {
    @AppStorage("Riverhead.colorScheme") private var colorScheme = "system"

    var body: some View {
        PageScroll("Settings", topic: .help, intro: "How the app looks, how it works with your iPhone’s own settings, and what it does with data.") {
            PageCard(title: "Appearance", subtitle: "Light, dark, or the same as your iPhone.") {
                Picker("Appearance", selection: $colorScheme) {
                    Text("As the iPhone").tag("system")
                    Text("Light").tag("light")
                    Text("Dark").tag("dark")
                }
                .pickerStyle(.segmented)
            }
            PageCard(title: "Easier to read and use", subtitle: "The app follows these settings on your iPhone.") {
                fact("Text size", "Settings, Display & Brightness, Text Size.")
                fact("Increase Contrast", "Settings, Accessibility, Display & Text Size. Borders get sharper and words darker.")
                fact("VoiceOver", "Settings, Accessibility, VoiceOver. Buttons, sliders and headings have names it can read. No one has tried every screen with it yet.")
                fact("Reduce Motion", "Settings, Accessibility, Motion. Sections open without sliding.")
                NavigationLink {
                    WebContentView(url: accessibilityHelpURL, title: "Accessibility help")
                } label: {
                    PageLinkLabel(title: "Accessibility help", detail: "Tell us if something doesn’t work for you.")
                }
                .buttonStyle(.plain)
            }
            PageCard(title: "Data and privacy") {
                Text("The app counts which screens are used, with Google Analytics for Firebase, and shows one small Google banner. Neither uses your device’s ad identifier unless you allow tracking, which you can change in Settings, Privacy & Security, Tracking.")
                    .font(.subheadline)
                    .foregroundStyle(RiverheadTheme.textBody)
                    .fixedSize(horizontal: false, vertical: true)
                NavigationLink {
                    TrustPrivacyView()
                } label: {
                    PageLinkLabel(title: "What the app keeps, and where")
                }
                .buttonStyle(.plain)
            }
            PageCard(title: "About") {
                NavigationLink {
                    AboutAppView()
                } label: {
                    PageLinkLabel(title: "About this app")
                }
                .buttonStyle(.plain)
                Divider()
                LabeledContent("Version", value: Self.version)
                    .font(.subheadline)
            }
        }
    }

    private func fact(_ title: String, _ text: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.subheadline.bold()).foregroundStyle(RiverheadTheme.title)
            Text(text).font(.subheadline).foregroundStyle(RiverheadTheme.textBody)
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .combine)
    }

    private static var version: String {
        let info = Bundle.main.infoDictionary
        return "\(info?["CFBundleShortVersionString"] as? String ?? "unknown") (\(info?["CFBundleVersion"] as? String ?? "0"))"
    }
}

#Preview {
    NavigationStack { SettingsView() }
}
