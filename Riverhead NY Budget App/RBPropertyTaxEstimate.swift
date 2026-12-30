//
//  RBPropertyTaxEstimate.swift
//  Riverhead NY Budget App
//

import Foundation

struct RBPropertyTaxEstimate: Equatable {
    var assessedValue: Double
    var exemptions: Double
    var ratePerThousand: Double

    var sanitizedExemptions: Double { max(exemptions, 0) }
    var sanitizedRate: Double { max(ratePerThousand, 0) }
    var taxableAssessedValue: Double { max(assessedValue - sanitizedExemptions, 0) }
    var annualTax: Double { taxableAssessedValue / 1000.0 * sanitizedRate }
    var monthlyTax: Double { annualTax / 12.0 }
}

enum RBPropertyTaxRateSource: Equatable {
    case generalTown
    case generalTownAndHighway
    case totalTownWide
    case custom

    var label: String {
        switch self {
        case .generalTown:
            return "\(Self.yearLabel) Adopted Budget: General Town"
        case .generalTownAndHighway:
            return "\(Self.yearLabel) Adopted Budget: General Town + Highway"
        case .totalTownWide:
            return "\(Self.yearLabel) Adopted Budget: Total Town Wide (General + Highway + Street Lighting)"
        case .custom:
            return "Custom user-entered rate"
        }
    }

    /// The newest adopted budget's year, whose rate table the presets use.
    static var yearLabel: String { BudgetStages.currentYear.map(String.init) ?? "2027" }

    static func classify(
        rate: Double,
        generalTownRate: Double,
        highwayRate: Double,
        streetLightingRate: Double
    ) -> RBPropertyTaxRateSource {
        if rate.isApproximately(generalTownRate) {
            return .generalTown
        }

        if rate.isApproximately(generalTownRate + highwayRate) {
            return .generalTownAndHighway
        }

        if rate.isApproximately(generalTownRate + highwayRate + streetLightingRate) {
            return .totalTownWide
        }

        return .custom
    }
}

/// The assessed value My Taxes and Settings share, and a one-time correction to it.
enum SavedAssessedValue {
    static let key = "tax_assessed_value"
    static let oldStart: Double = 450_000
    private static let correctedKey = "tax_assessed_start_corrected"

    /// The calculators used to start at an assessed value of $450,000, nearly ten times a
    /// typical home's, and "Reset" saved it. Drop that value once, so a phone that still has
    /// it starts from the typical home. Any other value was the reader's own, and stays.
    static func dropOldStart(in defaults: UserDefaults = .standard) {
        guard !defaults.bool(forKey: correctedKey) else { return }
        if defaults.double(forKey: key) == oldStart {
            defaults.removeObject(forKey: key)
        }
        defaults.set(true, forKey: correctedKey)
    }
}

extension Double {
    func isApproximately(_ other: Double, tolerance: Double = 0.0001) -> Bool {
        abs(self - other) <= tolerance
    }
}
