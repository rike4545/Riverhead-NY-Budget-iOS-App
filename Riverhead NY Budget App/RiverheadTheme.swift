//
//  RiverheadTheme.swift
//  Riverhead NY Budget App
//
//  One theme for the app, in the website's colours: a flat page, plain cards
//  with a thin border, and navy headers. No gradients and no shadows.
//
//  IMPORTANT
//  - Many views in this project reference `RiverheadTheme.Surface.page` and `.card`.
//  - This file preserves legacy aliases (primaryBlue, gold, tint, border, slateText,
//    Color.page / .card, etc.) so existing views compile.
//

import SwiftUI

enum RiverheadTheme {

    // MARK: - Brand Palette (sampled from townofriverheadny.gov)

    /// Deep navy — extracted directly from townofriverheadny.gov's own CSS variables (#284A69).
    static let brandNavy: Color = Color(red: 0.157, green: 0.290, blue: 0.412)

    /// Medium header/nav blue — extracted directly from townofriverheadny.gov's own CSS variables (#4A7297).
    static let brandBlue: Color = Color(red: 0.290, green: 0.447, blue: 0.592)

    /// Shoreline / pie-chart blue accent (#4285A7).
    static let brandSky: Color = Color(red: 0.259, green: 0.522, blue: 0.655)

    /// Soft teal used in charts / accents (#8DBABE).
    static let brandTeal: Color = Color(red: 0.553, green: 0.729, blue: 0.745)

    /// Gold stripe from the logo (#BDAC34).
    static let brandGold: Color = Color(red: 0.741, green: 0.675, blue: 0.204)

    /// Warm sand used as a low-volume complement to the shoreline blues.
    static let brandSand: Color = Color(red: 0.812, green: 0.760, blue: 0.541)

    /// Fresh civic green used sparingly for positive signals and service cards.
    static let brandMint: Color = Color(red: 0.290, green: 0.595, blue: 0.520)

    /// Warm civic accent for alerts, deadlines, and calls to action.
    static let brandCoral: Color = Color(red: 0.775, green: 0.314, blue: 0.235)

    /// The page behind everything: the website's `--rbl-page`.
    static let brandBackground: Color = web(0xF0F4F7, 0x0C141D)

    /// A card on that page: the website's `--rbl-surface`.
    static let brandCard: Color = web(0xFFFFFF, 0x172331)

    /// The navy behind a screen's heading: the website's `--rbl-fill-brand`.
    /// Text on it is white in both modes.
    static let headerFill: Color = web(0x1D405D, 0x102B42)

    /// One of the website's colours, from its light and dark hex values
    /// (web/app/layout.tsx and web/app/site.css).
    static func web(_ light: UInt32, _ dark: UInt32) -> Color {
        Color(uiColor: UIColor { trait in
            UIColor(webHex: trait.userInterfaceStyle == .dark ? dark : light)
        })
    }

    // MARK: - Core Tokens (used by the app)

    /// Primary Riverhead blue used across the app (deep navy).
    static let primaryBlue: Color = brandNavy

    /// Adaptive accent: navy in light mode, lighter sky-blue in dark mode so it
    /// remains readable on dark surfaces without switching to a different brand color.
    static let accent: Color = Color(
        uiColor: UIColor { trait in
            trait.userInterfaceStyle == .dark
            // Lighter variant (#4E9FC8) — readable on dark gray / near-black backgrounds.
            ? UIColor(red: 0.306, green: 0.624, blue: 0.784, alpha: 1.0)
            // Original navy (#19537B) — works on light backgrounds.
            : UIColor(red: 0.157, green: 0.290, blue: 0.412, alpha: 1.0)
        }
    )

    /// Legacy alias used in older views (same as `accent`).
    static let tint: Color = accent

    /// Gold accent for callouts, highlights, and budget key figures.
    static let gold: Color = brandGold

    /// Legacy alias sometimes used in older code.
    static let accentGold: Color = gold

    // MARK: - Surfaces

    /// App-wide background color (behind everything).
    static let background: Color = brandBackground

    /// Default card / panel background (lists, tiles, panels).
    static let cardBackground: Color = brandCard

    /// Standard app surfaces.
    enum Surface {
        /// Page background (behind scrolling content)
        static var page: Color { RiverheadTheme.background }

        /// Card / tile background
        static var card: Color { RiverheadTheme.cardBackground }

        /// A step up from a card, for controls that sit on one: `--rbl-surface-2`
        /// in dark mode, white in light.
        static let elevated: Color = RiverheadTheme.web(0xFFFFFF, 0x1C2A39)

        /// Slightly different surface you can use for inset areas
        static var inset: Color { RiverheadTheme.background.opacity(0.985) }
    }

    /// If any older code expects a single surface color, use this.
    static var surface: Color { cardBackground }

    /// Subtle border / divider color for cards and panels.
    static let softBorder: Color = Color(
        uiColor: UIColor { trait in
            trait.userInterfaceStyle == .dark
            ? UIColor.white.withAlphaComponent(0.18)
            : UIColor.black.withAlphaComponent(0.08)
        }
    )

    /// Legacy alias used by some older views for border color.
    static let border: Color = softBorder

    /// Compatibility alias used by some Shift views.
    static let cardStroke: Color = softBorder

    /// Slightly muted background that can be used behind secondary sections.
    static let mutedBackground: Color = background.opacity(0.96)

    // MARK: - Text

    static let textPrimary: Color = Color.primary
    static let textSecondary: Color = Color.secondary

    /// Legacy alias used by some older views.
    static let slateText: Color = textSecondary

    // MARK: - Flat fills kept as gradients

    /// The flat navy of a screen's heading. A `LinearGradient` in type only, for
    /// the screens written when it blended four colours.
    static var headerGradient: LinearGradient {
        LinearGradient(colors: [headerFill, headerFill], startPoint: .top, endPoint: .bottom)
    }

    /// The flat page. A `LinearGradient` in type only, for the same reason.
    static var backgroundGradient: LinearGradient {
        LinearGradient(colors: [background, background], startPoint: .top, endPoint: .bottom)
    }

    static let townAccentPalette: [Color] = [
        brandNavy,
        brandBlue,
        brandSky,
        brandTeal,
        brandGold,
        brandMint
    ]

    static func townAccent(for key: String) -> Color {
        let scalarTotal = key.unicodeScalars.reduce(0) { $0 + Int($1.value) }
        return townAccentPalette[abs(scalarTotal) % townAccentPalette.count]
    }
}

extension UIColor {
    /// A colour from a web hex value: `UIColor(webHex: 0x1D405D)`.
    convenience init(webHex hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}

// MARK: - Legacy Color helpers used by older views

extension Color {
    /// Static "page" background used in some budget views.
    static var page: Color { RiverheadTheme.background }

    /// Static "card" surface used in some budget views.
    static var card: Color { RiverheadTheme.cardBackground }

    /// Instance "page" alias so older code like `Color.white.page` still compiles.
    var page: Color { RiverheadTheme.background }

    /// Instance "card" alias used in some older views.
    var card: Color { RiverheadTheme.cardBackground }
}
