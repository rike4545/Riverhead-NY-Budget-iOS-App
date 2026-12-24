//
//  ReadableColorsTests.swift
//  Riverhead NY Budget AppTests
//
//  Every colour the screens use for words, measured the way WCAG 2.1 AA asks: at least 4.5 to 1 against a card, the page,
//  a raised control and a pale tint of itself (a badge), in light and dark mode. The federal rule on state and local
//  government apps names that standard. It does not bind this app, but it is the bar.
//

import SwiftUI
import Testing
import UIKit
@testable import Riverhead_NY_Budget_App

@MainActor
struct ReadableColorsTests {
    private struct RGB {
        var r, g, b: Double

        /// Relative luminance, from the WCAG definition.
        var light: Double {
            func linear(_ v: Double) -> Double { v <= 0.04045 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
            return 0.2126 * linear(r) + 0.7152 * linear(g) + 0.0722 * linear(b)
        }

        func contrast(with other: RGB) -> Double {
            (max(light, other.light) + 0.05) / (min(light, other.light) + 0.05)
        }

        /// This colour at `share` over another.
        func tint(_ share: Double, over base: RGB) -> RGB {
            RGB(r: r * share + base.r * (1 - share), g: g * share + base.g * (1 - share), b: b * share + base.b * (1 - share))
        }
    }

    private func resolve(_ color: Color, _ style: UIUserInterfaceStyle) -> RGB {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        UIColor(color).resolvedColor(with: UITraitCollection(userInterfaceStyle: style)).getRed(&r, green: &g, blue: &b, alpha: &a)
        #expect(a == 1, "a colour for words is never see-through")
        return RGB(r: r, g: g, b: b)
    }

    private let words: [(String, Color)] = [
        ("textSecondary", RiverheadTheme.textSecondary), ("accent", RiverheadTheme.accent),
        ("brandNavy", RiverheadTheme.brandNavy), ("brandBlue", RiverheadTheme.brandBlue), ("brandSky", RiverheadTheme.brandSky),
        ("brandTeal", RiverheadTheme.brandTeal), ("brandGold", RiverheadTheme.brandGold), ("brandMint", RiverheadTheme.brandMint),
        ("brandCoral", RiverheadTheme.brandCoral), ("AccentColor", Color("AccentColor")),
        ("green", RiverheadTheme.Ink.green), ("orange", RiverheadTheme.Ink.orange), ("red", RiverheadTheme.Ink.red),
        ("yellow", RiverheadTheme.Ink.yellow), ("blue", RiverheadTheme.Ink.blue), ("teal", RiverheadTheme.Ink.teal),
        ("mint", RiverheadTheme.Ink.mint), ("cyan", RiverheadTheme.Ink.cyan), ("purple", RiverheadTheme.Ink.purple),
        ("indigo", RiverheadTheme.Ink.indigo), ("pink", RiverheadTheme.Ink.pink)
    ]

    @Test(arguments: [UIUserInterfaceStyle.light, .dark])
    func wordsCanBeRead(_ style: UIUserInterfaceStyle) {
        let mode = style == .dark ? "dark" : "light"
        let card = resolve(RiverheadTheme.cardBackground, style)
        let grounds = [("a card", card), ("the page", resolve(RiverheadTheme.background, style)), ("a control", resolve(RiverheadTheme.Surface.elevated, style))]
        for (name, color) in words {
            let ink = resolve(color, style)
            for (place, ground) in grounds + [("a tint of itself", ink.tint(0.14, over: card))] {
                let ratio = ink.contrast(with: ground)
                #expect(ratio >= 4.5, "\(name) on \(place) in \(mode) mode is \(ratio) to 1")
            }
        }
    }

    @Test(arguments: [UIUserInterfaceStyle.light, .dark])
    func wordsOnAFillCanBeRead(_ style: UIUserInterfaceStyle) {
        let white = RGB(r: 1, g: 1, b: 1), onFill = resolve(RiverheadTheme.onFill, style)
        for (name, fill) in [("headerFill", RiverheadTheme.headerFill), ("navyFill", RiverheadTheme.navyFill), ("buttonFill", RiverheadTheme.buttonFill)] {
            #expect(white.contrast(with: resolve(fill, style)) >= 4.5, "white on \(name)")
        }
        for (name, color) in words {
            #expect(onFill.contrast(with: resolve(color, style)) >= 4.5, "onFill on \(name)")
        }
    }

    /// Where a person says that something doesn't work for them. The web view opens only https pages.
    @Test func accessibilityHelpOpensTheSupportPage() {
        #expect(accessibilityHelpURL.absoluteString == "https://rb98.xyz/index.html#support")
    }
}
