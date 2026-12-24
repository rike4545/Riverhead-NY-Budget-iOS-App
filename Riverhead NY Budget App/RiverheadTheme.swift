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

    /// Deep navy, from townofriverheadny.gov's own CSS variables (#284A69), and a pale blue in dark mode, where navy
    /// words vanish. For a navy fill under white words, use `navyFill`.
    static let brandNavy: Color = web(0x284A69, 0x8DB6D6)

    // The Town's other colours, in shades that can be read. Its own sky (#4285A7), teal (#8DBABE), gold (#BDAC34),
    // mint and coral suit drawings: as words on a white card they measure 2.1 to 4.6 to 1, and navy on a dark card
    // measures 1.7. WCAG 2.1 AA asks for 4.5. The screens use each colour for words as well as bars, so each is darker
    // in light mode and lighter in dark mode. ReadableColorsTests measures them all.

    /// Medium header/nav blue: the Town's #4A7297, a little darker.
    static let brandBlue: Color = web(0x3F658A, 0x8DB6D6)

    /// Shoreline / pie-chart blue accent.
    static let brandSky: Color = web(0x28637F, 0x79B8D6)

    /// Soft teal used in charts / accents.
    static let brandTeal: Color = web(0x29656A, 0x8DBABE)

    /// Gold stripe from the logo.
    static let brandGold: Color = web(0x735709, 0xD2C04E)

    /// Warm sand used as a low-volume complement to the shoreline blues.
    static let brandSand: Color = Color(red: 0.812, green: 0.760, blue: 0.541)

    /// Fresh civic green used sparingly for positive signals and service cards.
    static let brandMint: Color = web(0x1A6A4F, 0x6CC0AB)

    /// Warm civic accent for alerts, deadlines, and calls to action.
    static let brandCoral: Color = web(0xA63C2A, 0xF2917F)

    /// The page behind everything: the website's `--rbl-page`.
    static let brandBackground: Color = web(0xF0F4F7, 0x0C141D)

    /// A card on that page: the website's `--rbl-surface`.
    static let brandCard: Color = web(0xFFFFFF, 0x172331)

    /// The navy behind a screen's heading: the website's `--rbl-fill-brand`.
    /// Text on it is white in both modes.
    static let headerFill: Color = web(0x1D405D, 0x102B42)

    /// A navy circle or badge under white words, in both modes.
    static let navyFill: Color = web(0x284A69, 0x2F6C8F)

    /// The fill of a prominent button, whose label the system sets in white in both modes.
    static let buttonFill: Color = navyFill

    /// Words on a fill made of an accent or an `Ink`: white on the dark fills of light mode, navy on the pale fills of
    /// dark mode. The website's `--rbl-on-fill`.
    static let onFill: Color = web(0xFFFFFF, 0x102B42)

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

    /// Adaptive accent: navy in light mode, the website's pale blue in dark mode.
    static let accent: Color = brandNavy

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

    /// Captions, notes and units. Apple's `.secondary` gray measures 3.4 to 1 on a white card; this is the website's
    /// `--rbl-text-muted`, a little darker so it can also sit on a tint.
    static let textSecondary: Color = web(0x566479, 0x9AABBA)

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

// MARK: - Colours for words

// Apple's system colours are made for fills. As words on a white card `.orange` measures 2.3 to 1, `.green` 2.2, `.teal`
// 2.2 and the gray `.secondary` 3.4, and WCAG 2.1 AA asks for 4.5. These are the same hues, darker in light mode and
// lighter in dark mode, so each can be read on a card, on the page and on a pale tint of itself (a badge). Use them for
// words, symbols and charts in place of the system's. ReadableColorsTests measures them all.
extension RiverheadTheme {
    enum Ink {
        static let green: Color = RiverheadTheme.web(0x166534, 0x4ADE80)
        static let orange: Color = RiverheadTheme.web(0x984408, 0xFBBF24)
        static let red: Color = RiverheadTheme.web(0xB3201C, 0xF98B8B)
        static let yellow: Color = RiverheadTheme.web(0x735709, 0xFACC15)
        static let blue: Color = RiverheadTheme.web(0x1D4ED8, 0x8ABAFF)
        static let teal: Color = RiverheadTheme.web(0x115E59, 0x5EEAD4)
        static let mint: Color = RiverheadTheme.web(0x1A6A4F, 0x6EE7B7)
        static let cyan: Color = RiverheadTheme.web(0x0E6377, 0x67D9EE)
        static let purple: Color = RiverheadTheme.web(0x6D28A8, 0xD0A8F5)
        static let indigo: Color = RiverheadTheme.web(0x4338CA, 0xA5B0FB)
        static let pink: Color = RiverheadTheme.web(0xA21A5B, 0xF59AC2)
    }
}

// Public because a public view's default colour can only name something public.
extension ShapeStyle where Self == Color {
    /// Captions, notes and units, in place of `.secondary`.
    public static var muted: Color { RiverheadTheme.textSecondary }
    public static var inkGreen: Color { RiverheadTheme.Ink.green }
    public static var inkOrange: Color { RiverheadTheme.Ink.orange }
    public static var inkRed: Color { RiverheadTheme.Ink.red }
    public static var inkYellow: Color { RiverheadTheme.Ink.yellow }
    public static var inkBlue: Color { RiverheadTheme.Ink.blue }
    public static var inkTeal: Color { RiverheadTheme.Ink.teal }
    public static var inkMint: Color { RiverheadTheme.Ink.mint }
    public static var inkCyan: Color { RiverheadTheme.Ink.cyan }
    public static var inkPurple: Color { RiverheadTheme.Ink.purple }
    public static var inkIndigo: Color { RiverheadTheme.Ink.indigo }
    public static var inkPink: Color { RiverheadTheme.Ink.pink }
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
