import SwiftUI

struct RiverheadCampaignContributionsView: View {
    private let examples: [DonationExample] = [
        .init(label: "Donation #1", amount: 225),
        .init(label: "Donation #2", amount: 250),
        .init(label: "Donation #3", amount: 300),
        .init(label: "Donation #4", amount: 300)
    ]

    private var aggregateTotal: Int {
        examples.reduce(0) { $0 + $1.amount }
    }

    private var exceedsThreshold: Bool {
        aggregateTotal > 1000
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                scenarioCard
                headerCard
                coreRuleCard
                aggregationCard
                relatedPartyCard
                thresholdCard
                electoralContributionLimitsCard
                familyAggregateLimitCard
                constitutedCommitteeRulesCard
                recusalDisclosureCard
                allowedVsProhibitedCard
                claimVsCodeCard
                rebuttalCard
                takeawayCard
            }
            .padding(20)
        }
        .background(RiverheadTheme.backgroundGradient.ignoresSafeArea())
        .navigationTitle("Campaign Donations")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private extension RiverheadCampaignContributionsView {
    var scenarioCard: some View {
        InfoCard(title: "Scenario", systemImage: "questionmark.circle") {
            VStack(alignment: .leading, spacing: 12) {
                Text("Original Question")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)

                Text("A developer contributes $225 to a Town official's campaign and later is awarded a Town contract. Does this violate the Town's ethics code?")
                    .fixedSize(horizontal: false, vertical: true)

                Divider()

                Text("Key Detail")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)

                Text("A single $225 contribution is below the $1,000 aggregation threshold, so it does not automatically trigger conflict-of-interest disclosure or recusal requirements under §113-4(B)(1)(f).")
                    .fixedSize(horizontal: false, vertical: true)

                HighlightBox(
                    title: "Why this matters",
                    message: "The ethics code evaluates total contributions from the same donor over a campaign, not just one payment in isolation."
                )
            }
        }
    }

    var headerCard: some View {
        InfoCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Riverhead Ethics Code")
                    .font(.title.bold())
                    .accessibilityAddTraits(.isHeader)

                Text("How aggregated campaign donations are treated under Town Code §§ 113-4 and 113-5.")
                    .font(.body)
                    .foregroundStyle(.muted)

                HStack(spacing: 10) {
                    TagView(title: "Threshold", value: ">$1,000")
                    TagView(title: "Focus", value: "Disclosure")
                    TagView(title: "Topic", value: "Aggregation")
                }
            }
        }
    }

    var coreRuleCard: some View {
        InfoCard(title: "1. Core Rule", systemImage: "building.columns") {
            VStack(alignment: .leading, spacing: 12) {
                Text("Under §113-4(B)(1)(f), campaign contributions aggregating more than $1,000 from the same person during the current or most recent campaign trigger conflict-of-interest scrutiny.")
                    .fixedSize(horizontal: false, vertical: true)

                HighlightBox(
                    title: "What matters most",
                    message: "The code looks at the combined total from the same donor, not just each individual contribution by itself."
                )
            }
        }
    }

    var aggregationCard: some View {
        InfoCard(title: "2. Aggregation Example", systemImage: "sum") {
            VStack(alignment: .leading, spacing: 14) {
                ForEach(examples) { example in
                    HStack {
                        Text(example.label)
                        Spacer()
                        Text(example.amount.currencyString)
                            .fontWeight(.semibold)
                    }
                    .font(.body)
                    .padding(.vertical, 2)
                }

                Divider()

                HStack {
                    Text("Aggregate Total")
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    Text(aggregateTotal.currencyString)
                        .font(.headline)
                        .foregroundStyle(exceedsThreshold ? .inkRed : .primary)
                }

                Label(
                    exceedsThreshold
                    ? "This total exceeds the $1,000 threshold."
                    : "This total does not exceed the $1,000 threshold.",
                    systemImage: exceedsThreshold ? "exclamationmark.triangle.fill" : "checkmark.circle.fill"
                )
                .font(.subheadline.weight(.medium))
                .foregroundStyle(exceedsThreshold ? .inkRed : .inkGreen)
            }
        }
    }

    var thresholdCard: some View {
        InfoCard(title: "4. What Changes After $1,000", systemImage: "point.topleft.down.curvedto.point.bottomright.up") {
            VStack(alignment: .leading, spacing: 12) {
                BulletRow(text: "The donor becomes a conflict-sensitive party under the ethics code.")
                BulletRow(text: "The official must be careful not to act in a way they know may improperly benefit that donor.")
                BulletRow(text: "The relationship is no longer something that can be brushed aside as a series of unrelated small donations.")
            }
        }
    }

    var relatedPartyCard: some View {
        InfoCard(title: "3. Related-Party Watch", systemImage: "person.2.badge.gearshape") {
            VStack(alignment: .leading, spacing: 12) {
                Text("The scorecard should not stop at one corporate donor name. For Petrocelli-related matters, the watch list covers all Petrocelli-named business entities, individual family members, and public-profile hospitality names when any of those names appear in campaign filings from 2005 through 2026.")
                    .fixedSize(horizontal: false, vertical: true)

                Text("Business entities to search")
                    .font(.subheadline.bold())

                BulletRow(text: "J Petrocelli Construction")
                BulletRow(text: "J Petrocelli Construction Inc")
                BulletRow(text: "J. Petrocelli Cont. Inc")
                BulletRow(text: "J. Petrocelli Contracting")
                BulletRow(text: "J. Petrocelli Contracting, Inc.")
                BulletRow(text: "J. Petrocelli Development Inc")
                BulletRow(text: "J. Petrocelli Development Associates")
                BulletRow(text: "J Petrocelli Wine Cellars LLC")
                BulletRow(text: "J. Petrocelli Cellars, LLC")
                BulletRow(text: "Hp East End Riverhead LLC (Hyatt Place Long Island / East End)")
                BulletRow(text: "J. Petrocelli Riverhead Town Square LLC")

                Text("Individuals to search")
                    .font(.subheadline.bold())

                BulletRow(text: "M. Petrocelli")
                BulletRow(text: "Marie Petrocelli")
                BulletRow(text: "Michael Petrocelli")
                BulletRow(text: "Jennifer Petrocelli")
                BulletRow(text: "Jacqueline Phillips")
                BulletRow(text: "Alexandra Bussi")

                Text("Hospitality and affiliated assets")
                    .font(.subheadline.bold())

                BulletRow(text: "The Preston House, Atlantis Banquets, Sea Star Ballroom, Taste the East End, Raphael Vineyard, Long Island Aquarium, and Hyatt Place Long Island / East End.")

                Divider()

                BulletRow(text: "Donation lookup window: 2005 through 2026. Check all filings in this range before concluding a name does not appear.")
                BulletRow(text: "Entity donations and individual donations should be tallied together to test the $1,000 aggregation threshold.")
                BulletRow(text: "Related-party matches are not automatic proof of coordination, price fixing, favoritism, or quid pro quo conduct.")
                BulletRow(text: "They are a prompt to ask whether officials disclosed the relationship before acting on contracts, land sales, PILOTs, parking, zoning, or approvals involving the same developer interest.")
                BulletRow(text: "Public-source basis includes Schneps / QNS and Dan's Papers profiles describing Petrocelli family roles in Riverhead hospitality businesses.")

                HighlightBox(
                    title: "Plain-English rule",
                    message: "Do not treat one $225 check as the whole story. Search every entity and family name in this watch list across the full 2005–2026 window before drawing a conclusion."
                )
            }
        }
    }

    var recusalDisclosureCard: some View {
        InfoCard(title: "5. Recusal vs. Disclosure", systemImage: "person.text.rectangle") {
            VStack(spacing: 12) {
                ComparisonRow(
                    title: "Appointed Officials",
                    detail: "Must recuse from the matter once the conflict category is triggered."
                )

                ComparisonRow(
                    title: "Elected Officials",
                    detail: "May continue to participate, but the relationship must be disclosed as part of the public record."
                )
            }
        }
    }

    var allowedVsProhibitedCard: some View {
        InfoCard(title: "6. Allowed vs. Prohibited", systemImage: "checkmark.shield") {
            VStack(alignment: .leading, spacing: 16) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Still Allowed")
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                    BulletRow(text: "Receiving lawful campaign contributions")
                    BulletRow(text: "Adding together smaller donations for threshold analysis")
                    BulletRow(text: "An elected official participating after proper disclosure")
                }

                Divider()

                VStack(alignment: .leading, spacing: 8) {
                    Text("Not Allowed")
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                    BulletRow(text: "Quid pro quo arrangements")
                    BulletRow(text: "Steering contracts or approvals in exchange for support")
                    BulletRow(text: "Concealing a relationship that must be disclosed")
                }
            }
        }
    }

    var claimVsCodeCard: some View {
        InfoCard(title: "7. Claim vs. Code", systemImage: "square.split.2x2") {
            VStack(spacing: 12) {
                SideBySideRow(
                    leftTitle: "Claim",
                    leftDetail: "$225 donation -> contract award = violation",
                    rightTitle: "Code",
                    rightDetail: "Below $1,000 threshold; no automatic conflict category triggered"
                )

                SideBySideRow(
                    leftTitle: "Claim",
                    leftDetail: "Any donor relationship requires recusal",
                    rightTitle: "Code",
                    rightDetail: "Recusal/disclosure tied to specific triggers (e.g., >$1,000 or financial interest)"
                )

                SideBySideRow(
                    leftTitle: "Claim",
                    leftDetail: "Small donations are irrelevant",
                    rightTitle: "Code",
                    rightDetail: "Small donations aggregate; rules apply once total exceeds $1,000"
                )

                SideBySideRow(
                    leftTitle: "Claim",
                    leftDetail: "Contract award proves wrongdoing",
                    rightTitle: "Code",
                    rightDetail: "Violation depends on process, disclosure, and absence of quid pro quo"
                )
            }
        }
    }

    var rebuttalCard: some View {
        InfoCard(title: "8. Rebuttal to the Issue", systemImage: "bubble.left.and.exclamationmark.bubble.right") {
            VStack(alignment: .leading, spacing: 12) {
                Text("Claim")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)

                Text("A $225 campaign donation from a developer automatically means the later contract award was unethical or illegal.")
                    .fixedSize(horizontal: false, vertical: true)

                Divider()

                Text("Rebuttal")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)

                BulletRow(text: "A single $225 contribution is below the code's $1,000 aggregation threshold for campaign-contributor conflict treatment.")
                BulletRow(text: "That amount alone does not automatically require recusal or transactional disclosure under the specific contributor provision.")
                BulletRow(text: "Winning a Town contract later is not, by itself, proof of a violation. The legal question turns on process, disclosure obligations, and whether there was any improper exchange.")
                BulletRow(text: "The stronger ethics concern arises when multiple donations from the same donor aggregate above the threshold or when facts suggest favoritism, steering, or quid pro quo conduct.")

                HighlightBox(
                    title: "Plain-English rebuttal",
                    message: "The appearance of a connection may create political criticism, but the code does not treat every small lawful donation followed by later Town business as an automatic ethics violation."
                )
            }
        }
    }

    var takeawayCard: some View {
        InfoCard(title: "9. Bottom Line", systemImage: "text.alignleft") {
            VStack(alignment: .leading, spacing: 12) {
                Text("Small donations do not avoid scrutiny forever. Once they aggregate to more than $1,000 from the same donor during the relevant campaign period, the ethics code treats the relationship as significant.")
                    .fixedSize(horizontal: false, vertical: true)

                HighlightBox(
                    title: "Plain-English summary",
                    message: "You cannot evade the rule by breaking one larger donor relationship into several smaller checks."
                )
            }
        }
    }

    var electoralContributionLimitsCard: some View {
        InfoCard(title: "Electoral Contribution Limits (§ 14-114)", systemImage: "dollarsign.square") {
            VStack(alignment: .leading, spacing: 12) {
                Text("Separate from the ethics code, NY Election Law § 14-114 caps how much any individual, corporation, PAC, or union may contribute to a candidate per election. For Town of Riverhead in 2026:")
                    .fixedSize(horizontal: false, vertical: true)

                VStack(alignment: .leading, spacing: 6) {
                    Text("Per contributor, per election")
                        .font(.subheadline.bold())
                    LimitRow(label: "General election", value: "$1,219.30")
                    LimitRow(label: "Any primary", value: "$1,000.00")
                    LimitRow(label: "Corporations, PACs & unions", value: "Same per-candidate limits")
                }

                HighlightBox(
                    title: "Corporate aggregate cap",
                    message: "Corporations also face a $5,000 statewide aggregate limit per calendar year across all NY political contributions combined under § 14-116 — separate from, and in addition to, the per-candidate limit."
                )

                Text("Source: Suffolk County BOE 2026 Comprehensive Limits Report; NCSL 2025–26 State Limits on Contributions to Candidates.")
                    .font(.caption)
                    .foregroundStyle(.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    var familyAggregateLimitCard: some View {
        InfoCard(title: "Family Aggregate Cap (§ 14-114)", systemImage: "person.3") {
            VStack(alignment: .leading, spacing: 12) {
                Text("On top of the per-person limit, § 14-114 caps the combined total that all immediate family members may contribute to a single candidate per election.")
                    .fixedSize(horizontal: false, vertical: true)

                Text("Immediate family: child, parent, grandparent, sibling, and their spouses.")
                    .font(.subheadline)
                    .foregroundStyle(.muted)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(alignment: .leading, spacing: 6) {
                    Text("All family members combined — Town of Riverhead 2026")
                        .font(.subheadline.bold())
                    LimitRow(label: "General election", value: "$6,335.25")
                    LimitRow(label: "Democratic primary", value: "$1,728.50")
                    LimitRow(label: "Republican primary", value: "$2,229.75")
                }

                HighlightBox(
                    title: "Formula",
                    message: "Family aggregate = ¼ × registered voters in the district. For Riverhead town-wide races: ¼ × 25,341 total registered = $6,335.25 (general); primary uses registered party voters only."
                )

                Text("Source: Suffolk County BOE voter enrollment, Feb 20, 2026 (25,341 total; 6,914 Democrats; 8,919 Republicans).")
                    .font(.caption)
                    .foregroundStyle(.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    var constitutedCommitteeRulesCard: some View {
        InfoCard(title: "Party Committee Rules (Constituted Committees)", systemImage: "building.2") {
            VStack(alignment: .leading, spacing: 12) {
                Text("Constituted (party) committees operate under a separate, more permissive limit schedule than candidate committees.")
                    .fixedSize(horizontal: false, vertical: true)

                VStack(alignment: .leading, spacing: 6) {
                    Text("2026 limits — Suffolk County constituted committees")
                        .font(.subheadline.bold())
                    LimitRow(label: "Individual (per calendar year)", value: "$117,300")
                    LimitRow(label: "Corporate (statewide aggregate)", value: "$5,000")
                    LimitRow(label: "Housekeeping fund", value: "No limit")
                }

                HighlightBox(
                    title: "Housekeeping",
                    message: "No contribution limits apply to funds designated for housekeeping expenses. Only constituted committees may maintain a housekeeping fund for physical headquarters upkeep."
                )

                Text("Source: Suffolk County BOE 2026 Comprehensive Limits Report; NCSL 2025–26.")
                    .font(.caption)
                    .foregroundStyle(.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

private struct DonationExample: Identifiable {
    let id = UUID()
    let label: String
    let amount: Int
}

private struct InfoCard<Content: View>: View {
    let title: String?
    let systemImage: String?
    @ViewBuilder let content: Content

    init(
        title: String? = nil,
        systemImage: String? = nil,
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.systemImage = systemImage
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if let title {
                HStack(spacing: 10) {
                    if let systemImage {
                        Image(systemName: systemImage)
                            .imageScale(.medium)
                    }

                    Text(title)
                        .font(.headline)
                }
            }

            content
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(.systemBackground))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.primary.opacity(0.08), lineWidth: 1)
        )
    }
}

private struct TagView: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title.uppercased())
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.muted)
            Text(value)
                .font(.subheadline.weight(.semibold))
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            Capsule(style: .continuous)
                .fill(Color(.tertiarySystemFill))
        )
    }
}

private struct HighlightBox: View {
    let title: String
    let message: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.subheadline.bold())
            Text(message)
                .font(.subheadline)
                .foregroundStyle(.muted)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }
}

private struct LimitRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(.muted)
            Spacer()
            Text(value)
                .font(.subheadline.weight(.semibold))
        }
    }
}

private struct BulletRow: View {
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "circle.fill")
                .font(.system(size: 7))
                .accessibilityHidden(true)
                .padding(.top, 6)
            Text(text)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct ComparisonRow: View {
    let title: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.headline)
            Text(detail)
                .font(.subheadline)
                .foregroundStyle(.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }
}

private struct SideBySideRow: View {
    let leftTitle: String
    let leftDetail: String
    let rightTitle: String
    let rightDetail: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .leading, spacing: 6) {
                Text(leftTitle)
                    .font(.caption.bold())
                    .foregroundStyle(.muted)
                Text(leftDetail)
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            Divider()

            VStack(alignment: .leading, spacing: 6) {
                Text(rightTitle)
                    .font(.caption.bold())
                    .foregroundStyle(.muted)
                Text(rightDetail)
                    .font(.subheadline)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Color(.secondarySystemGroupedBackground))
        )
    }
}

private extension BinaryInteger {
    var currencyString: String {
        let formatter = SharedFormatters.currency0
        return formatter.string(from: NSNumber(value: Int(self))) ?? "$\(self)"
    }
}

#Preview {
    NavigationStack {
        RiverheadCampaignContributionsView()
    }
}
