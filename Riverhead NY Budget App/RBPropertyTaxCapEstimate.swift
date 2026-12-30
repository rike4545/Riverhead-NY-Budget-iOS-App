//
//  RBPropertyTaxCapEstimate.swift
//  Riverhead NY Budget App
//

import Foundation

/// The published figures behind Riverhead's 2027 tax cap, where the app's two tax-cap
/// calculators start. Together the State's two factors allow 2.79% more than the 2026 levy,
/// the limit the Supervisor's letter gives in the 2027 Tentative Budget.
enum RiverheadTaxCap2027 {
    /// The 2026 adopted levy, every fund and district together.
    static let priorYearLevy: Double = BudgetStages.doc(2026, .adopted)?.totals.levy ?? 65_343_939
    /// The levy the Town Board adopted for 2027.
    static let adoptedLevy: Double = BudgetStages.doc(2027, .adopted)?.totals.levy ?? 66_516_005
    /// Riverhead's tax base growth factor, from the State Department of Taxation and Finance:
    /// https://www.tax.ny.gov/research/property/2027-cities-towns-tbgf.htm
    static let taxBaseGrowthFactor: Double = 1.0077
    /// The allowable levy growth for 2027, from the State Comptroller's release of July 15, 2026.
    static let allowableGrowthPercent: Double = 2.0
}

struct RBPropertyTaxCapEstimate: Equatable {
    var priorYearLevy: Double
    var cpiPercent: Double
    var taxBaseGrowthFactor: Double

    var sanitizedPriorYearLevy: Double { max(priorYearLevy, 0) }
    var sanitizedTaxBaseGrowthFactor: Double { max(taxBaseGrowthFactor, 0) }

    var allowableGrowthPercent: Double {
        min(0.02, max(0.0, cpiPercent / 100.0))
    }

    var illustrativeLevyLimit: Double {
        sanitizedPriorYearLevy * sanitizedTaxBaseGrowthFactor * (1.0 + allowableGrowthPercent)
    }

    var levyChangeAmount: Double {
        illustrativeLevyLimit - sanitizedPriorYearLevy
    }
}
