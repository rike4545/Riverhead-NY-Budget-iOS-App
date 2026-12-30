//
//  TownTaxReceipt.swift
//  Riverhead NY Budget App
//
//  Where a Town tax estimate goes, from the adopted budget's own figures: the
//  town-wide funds its rate is made of, and what the largest of them, the General
//  Fund, spends. My Taxes once showed typed-in shares here ("Police 32.5%"), called
//  illustrative. Every share below is worked out from the budget files instead.
//

import Foundation

enum TownTaxReceipt {

    // MARK: - The funds behind a rate

    /// One town-wide fund's part of a tax rate.
    struct FundPart: Identifiable, Equatable, Sendable {
        let name: String
        let rate: Double
        let share: Double

        var id: String { name }
    }

    /// The funds behind one of the adopted budget's rates, each at its own rate, as the
    /// website divides a Town bill (web/components/HomeTaxCard.tsx). Empty for a rate the
    /// reader typed in: the budget doesn't divide that one.
    static func fundParts(
        for source: RBPropertyTaxRateSource,
        general: Double,
        highway: Double,
        streetLighting: Double
    ) -> [FundPart] {
        let rates: [(name: String, rate: Double)]
        switch source {
        case .generalTown:
            rates = [("General Fund", general)]
        case .generalTownAndHighway:
            rates = [("General Fund", general), ("Highway Fund", highway)]
        case .totalTownWide:
            rates = [("General Fund", general), ("Highway Fund", highway), ("Street Lighting", streetLighting)]
        case .custom:
            rates = []
        }
        let total = rates.reduce(0) { $0 + $1.rate }
        guard total > 0 else { return [] }
        return rates.map { FundPart(name: $0.name, rate: $0.rate, share: $0.rate / total) }
    }

    // MARK: - What the General Fund pays for

    /// One thing the General Fund pays for, and its share of the whole fund.
    struct Use: Identifiable, Equatable, Sendable {
        let name: String
        let amount: Double
        let share: Double

        var id: String { name }
    }

    /// What the adopted General Fund budget spends. Nil when the line-by-line file is
    /// missing or does not add up to the adopted budget.
    static let generalFundUses: [Use]? = {
        guard let file = BudgetLines.file, BudgetLines.isAdopted else { return nil }
        let rows = uses(of: file.lines)
        return rows.isEmpty ? nil : rows
    }()

    /// The General Fund's lines added up: staff benefits as one item, transfers to other
    /// funds as another, then each department. The largest few are named, largest first,
    /// and the last row holds everything else, so the rows add up to the whole fund.
    static func uses(of lines: [BudgetLineRecord], naming count: Int = 7) -> [Use] {
        var amounts: [String: Double] = [:]
        for line in lines where line.isExpenditure && line.fund == "A01" {
            let name: String
            switch BudgetLines.group(line) {
            case .benefits: name = "Pensions, health insurance and other staff benefits"
            case .transfersAndDebt: name = "Transfers to other funds, mostly for debt"
            case .personalServices, .contractual, .equipment: name = departments[line.functionCode] ?? otherName
            }
            amounts[name, default: 0] += BudgetLines.value(line) ?? 0
        }

        let total = amounts.values.reduce(0, +)
        guard total > 0 else { return [] }

        let named = amounts
            .filter { $0.key != otherName && $0.value > 0 }
            .sorted { ($0.value, $1.key) > ($1.value, $0.key) }
            .prefix(count)
        var rows = named.map { Use(name: $0.key, amount: $0.value, share: $0.value / total) }

        let rest = total - rows.reduce(0) { $0 + $1.amount }
        if rest > 0.5 {
            rows.append(Use(name: otherName, amount: rest, share: rest / total))
        }
        return rows
    }

    static let otherName = "Every other department and cost"

    /// The General Fund's larger function codes, named as the website names them
    /// (web/lib/account-names.ts). A code not listed is counted in the last row.
    private static let departments: [String: String] = [
        "1110": "Justice Court",
        "1310": "Accounting",
        "1420": "Town Attorney",
        "1620": "Town Hall",
        "1625": "Buildings and grounds",
        "1680": "Information technology",
        "1910": "General liability insurance",
        "3120": "Police",
        "3620": "Building inspection",
        "3625": "Code enforcement",
        "6772": "Senior services",
        "8020": "Planning",
        "8686": "Community development",
    ]
}
