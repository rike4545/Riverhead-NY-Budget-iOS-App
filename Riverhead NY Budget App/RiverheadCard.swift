//
//  RiverheadCard.swift
//  Riverhead NY Budget App
//
//  One card surface for the whole app: a flat fill with a thin border, as on the
//  website. It used to be a translucent material with a shadow, which needed the
//  page's gradient behind it to read as a card; the page is one flat colour now,
//  so the card is plain, and there is nothing for Reduce Transparency to turn off.
//

import SwiftUI

extension RiverheadTheme {

    /// Corner radii, as a deliberate scale. The app had accumulated seventeen
    /// distinct values; these four cover what it actually needs, and `card`
    /// keeps the 16 that was already the most common by a wide margin.
    enum Radius {
        /// Badges, pills and inline chips.
        static let chip: CGFloat = 8
        /// Buttons, fields and inset rows.
        static let control: CGFloat = 12
        /// The standard card.
        static let card: CGFloat = 16
        /// Sheets, hero panels and anything full-bleed.
        static let hero: CGFloat = 22
    }

    enum CardPadding {
        static let standard: CGFloat = 16
        static let compact: CGFloat = 12
    }
}

/// The app's card surface. A card that carries a status says so in its own box:
/// `tint` colours the border and washes the fill, never a stripe down one side
/// (the website's DESIGN.md), and the card's text always names the status too.
struct RiverheadCardStyle: ViewModifier {
    let padding: CGFloat
    let radius: CGFloat
    let tint: Color?
    let elevated: Bool

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: radius, style: .continuous)

        return content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background((tint ?? .clear).opacity(0.07), in: shape)
            .background(elevated ? RiverheadTheme.Surface.elevated : RiverheadTheme.Surface.card, in: shape)
            .overlay(shape.strokeBorder(border, lineWidth: 1))
    }

    private var border: Color {
        tint.map { $0.opacity(0.55) } ?? RiverheadTheme.softBorder
    }
}

extension View {
    /// The app's standard card. Prefer this over a per-file copy.
    func riverheadCard(
        padding: CGFloat = RiverheadTheme.CardPadding.standard,
        radius: CGFloat = RiverheadTheme.Radius.card,
        tint: Color? = nil,
        elevated: Bool = false
    ) -> some View {
        modifier(
            RiverheadCardStyle(
                padding: padding,
                radius: radius,
                tint: tint,
                elevated: elevated
            )
        )
    }
}
