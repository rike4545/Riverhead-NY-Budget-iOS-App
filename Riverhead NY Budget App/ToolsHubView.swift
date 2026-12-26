//
//  ToolsHubView.swift
//  Riverhead NY Budget App
//
//  The Tools tab: everything that works something out or looks something up.
//

import SwiftUI

struct ToolsHubView: View {
    var body: some View {
        PageScroll(
            "Tools",
            topic: .help,
            intro: "Work out your own numbers, look up a record, or test an idea. What you type stays on this device."
        ) {
            HubCard("Look something up") {
                HubPage("/search/")
                HubPage("/payroll/")
                HubPage("/workforce-by-title/")
                HubPage("/funds/")
                HubPage("/programs/")
                HubPage("/compare/")
                HubPage("/outliers/")
                HubPage("/contracts/")
                HubPage("/glossary/")
                HubLink("The 2027 budget, line by line", "Every account line: what was spent, what was asked for and what was adopted.", symbol: "list.bullet.rectangle.fill", topic: .budget) { BudgetSupplementExplorerView() }
                HubLink("Town Code", "Search Riverhead’s laws on eCode360.", symbol: "books.vertical.fill", topic: .board) { ECode360ScrapeView() }
                HubLink("Map of Town projects", "Where the Town’s building projects are.", symbol: "map.fill", topic: .land) { RBCapitalProjectsMapView() }
            }
            HubCard("Work something out") {
                HubPage("/tax-bill/")
                HubPage("/taxpayer-impact/")
                HubPage("/scenarios/")
                HubPage("/three-year-outlook/")
                HubLink("Saved tax scenarios", "What a change in the levy would mean for one home. Save a few and compare them.", symbol: "tray.full.fill", topic: .taxes) { SavedScenariosView() }
                HubLink("2027 budget simulator", "This app’s September model: change its pay, savings and tax choices.", symbol: "slider.horizontal.3", topic: .budget) { BudgetSimulator2027View() }
                HubLink("2027 budget lab", "The same model by department, beside what the Board adopted.", symbol: "flask.fill", topic: .budget) { Budget2027LabView() }
                HubLink("Contract cost estimator", "What a raise costs over several years.", symbol: "function", topic: .pay) { ContractImpactEstimatorView() }
                HubLink("Contract raises, person by person", "What the unions’ contracts add to each salary.", symbol: "chart.line.uptrend.xyaxis", topic: .pay) { ContractScheduleIncreaseView() }
            }
            HubCard("Pay, worked out") {
                HubLink("Overtime and staffing", "How many jobs’ worth of overtime the police work, by rank.", symbol: "clock.badge.exclamationmark", topic: .pay) { OvertimeStaffingView() }
                HubLink("Separation pay", "What the Town owes and pays when people leave.", symbol: "figure.walk.departure", topic: .pay) { SeparationPayView() }
                HubLink("Police pay steps", "How police pay rises with each year of service.", symbol: "stairs", topic: .pay) { PoliceStepScheduleView() }
                HubLink("Purchasing power", "Whether Town pay has kept up with prices since 2018.", symbol: "cart.fill", topic: .pay) { PurchasingPowerView() }
                HubLink("The same job in other towns", "Riverhead’s salaries beside Southampton’s and Southold’s.", symbol: "arrow.left.arrow.right", topic: .pay) { PeerTitlePayView() }
            }
            HubCard("Money in politics") {
                HubPage("/campaign-finance/")
                HubPage("/donation-map/")
                HubLink("The $1,000 rule", "How gifts are added up under the Town’s ethics code, and what to look for in a filing.", symbol: "checkmark.shield.fill", topic: .elections) { RiverheadCampaignContributionsView() }
            }
            HubCard("Plan and write") {
                HubLink("Ask AI", "Questions about the budget, answered from this app’s figures.", symbol: "sparkles", topic: .help) { AskAIView() }
                HubLink("Meeting notes", "Your questions for a Town Board meeting.", symbol: "square.and.pencil", topic: .board) { MeetingNotesView() }
                HubPage("/fiscal-impact-helper/")
                HubLink("Energy and internet costs", "Checklists for a lower bill, and a list of internet service problems.", symbol: "bolt.fill", topic: .taxes) { CostOfLivingToolkitsView() }
                HubLink("Improvement projects", "Track a fix from the problem to the result, in five steps.", symbol: "checklist", topic: .spending) { SixSigmaProcessImprovementShiftView() }
            }
        }
    }
}

#Preview {
    NavigationStack { ToolsHubView() }
        .environment(RBBudgetStore())
}
