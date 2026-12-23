//
//  BudgetLiveTopic.swift
//  Riverhead NY Budget App
//
//  The website's nine topics, in its order, with its words and its colours
//  (web/lib/site-menu.ts, and "Topic colours" in web/app/site.css). A page
//  belongs to one topic everywhere: on the home screen, in the list of all
//  topics, and in the colour behind its icon.
//

import SwiftUI

enum BudgetLiveTopic: String, CaseIterable, Identifiable, Sendable {
    case taxes
    case budget
    case finances
    case spending
    case pay
    case board
    case land
    case elections
    case help

    var id: String { rawValue }

    var title: String {
        switch self {
        case .taxes: "Taxes"
        case .budget: "2027 budget"
        case .finances: "Finances"
        case .spending: "Spending"
        case .pay: "Pay and staff"
        case .board: "Town Board"
        case .land: "Land and projects"
        case .elections: "Elections"
        case .help: "Help"
        }
    }

    /// What is inside, in a few words.
    var hint: String {
        switch self {
        case .taxes: "Your bill, its limits and tax breaks"
        case .budget: "What was adopted and what changed"
        case .finances: "Revenue, funds, savings and debt"
        case .spending: "Police, roads, contracts and checks"
        case .pay: "What employees earn and who works where"
        case .board: "Votes, meetings and the people in office"
        case .land: "Downtown, Calverton, housing, farmland"
        case .elections: "Results, candidates and campaign money"
        case .help: "Start here, the glossary, sources and tools"
        }
    }

    var systemImage: String {
        switch self {
        case .taxes: "house.fill"
        case .budget: "book.fill"
        case .finances: "banknote.fill"
        case .spending: "cart.fill"
        case .pay: "person.2.fill"
        case .board: "building.columns.fill"
        case .land: "map.fill"
        case .elections: "checkmark.square.fill"
        case .help: "questionmark.circle.fill"
        }
    }

    /// A topic's four colours, from the same hue: `band` behind its content,
    /// `line` round it, `mark` for icons and bars, and `ink` for its words.
    /// `ink` on `band` or on a card is at least 7:1 in both modes, and `mark` 3:1.
    struct Colors: Sendable {
        let band: Color
        let line: Color
        let mark: Color
        let ink: Color
    }

    var colors: Colors { Self.palette[self] ?? Self.neutral }

    private static let neutral = Colors(
        band: RiverheadTheme.web(0xEBF0F4, 0x212629),
        line: RiverheadTheme.web(0xCCD6DD, 0x3B444A),
        mark: RiverheadTheme.web(0x6E8393, 0x94A8B6),
        ink: RiverheadTheme.web(0x404F5B, 0xC6D3DD)
    )

    private static let palette: [BudgetLiveTopic: Colors] = [
        .taxes: Colors(
            band: RiverheadTheme.web(0xE4F1FE, 0x182734),
            line: RiverheadTheme.web(0xBBD8F4, 0x2C455C),
            mark: RiverheadTheme.web(0x4285C1, 0x70AAE0),
            ink: RiverheadTheme.web(0x1E507B, 0xB0D6FA)
        ),
        .budget: Colors(
            band: RiverheadTheme.web(0xF8EEDC, 0x2D2413),
            line: RiverheadTheme.web(0xE5D2B0, 0x504022),
            mark: RiverheadTheme.web(0xA2781B, 0xC49E57),
            ink: RiverheadTheme.web(0x644701, 0xE7CEA1)
        ),
        .finances: Colors(
            band: RiverheadTheme.web(0xDDF5F3, 0x102A29),
            line: RiverheadTheme.web(0xAFDFDB, 0x1D4B48),
            mark: RiverheadTheme.web(0x04938E, 0x4AB9B2),
            ink: RiverheadTheme.web(0x025956, 0x9FDFDA)
        ),
        .spending: Colors(
            band: RiverheadTheme.web(0xFFEBE3, 0x332019),
            line: RiverheadTheme.web(0xF2CABB, 0x59392D),
            mark: RiverheadTheme.web(0xB96746, 0xDA8F72),
            ink: RiverheadTheme.web(0x753A22, 0xF7C4B0)
        ),
        .pay: Colors(
            band: RiverheadTheme.web(0xFEE9F2, 0x311F27),
            line: RiverheadTheme.web(0xEFC7D9, 0x573746),
            mark: RiverheadTheme.web(0xB3628A, 0xD48AAD),
            ink: RiverheadTheme.web(0x713654, 0xF3C0D7)
        ),
        .board: Colors(
            band: RiverheadTheme.web(0xEAEFFF, 0x202435),
            line: RiverheadTheme.web(0xC8D3F6, 0x39415D),
            mark: RiverheadTheme.web(0x687BC5, 0x8FA1E4),
            ink: RiverheadTheme.web(0x3C497E, 0xC2CFFD)
        ),
        .land: Colors(
            band: RiverheadTheme.web(0xE6F4E4, 0x1C291B),
            line: RiverheadTheme.web(0xC2DDBF, 0x334930),
            mark: RiverheadTheme.web(0x56914F, 0x80B57A),
            ink: RiverheadTheme.web(0x2E5929, 0xBADCB5)
        ),
        .elections: Colors(
            band: RiverheadTheme.web(0xF4EBFD, 0x2A2131),
            line: RiverheadTheme.web(0xDDCCEE, 0x4A3B57),
            mark: RiverheadTheme.web(0x936CB5, 0xB694D5),
            ink: RiverheadTheme.web(0x5B3E73, 0xDDC6F3)
        ),
        .help: neutral
    ]
}

/// A topic's icon on its own colour, at the size a row or a tile leads with.
struct BudgetLiveTopicIcon: View {
    let systemImage: String
    let topic: BudgetLiveTopic

    var body: some View {
        Image(systemName: systemImage)
            .font(.body.weight(.semibold))
            .foregroundStyle(topic.colors.ink)
            .frame(width: 38, height: 38)
            .background(topic.colors.band, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .accessibilityHidden(true)
    }
}
