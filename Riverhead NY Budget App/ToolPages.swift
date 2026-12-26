//
//  ToolPages.swift
//  Riverhead NY Budget App
//
//  The website's pages whose search or calculator is written for the app. Each is the page itself, drawn from its data,
//  with the app's own screens at the top in place of the website's controls.
//

import SwiftUI

/// A page of the website with the app's screens for it on top. The page's own controls are left out.
private struct ToolPage<Tools: View>: View {
    let name: String
    let heading: String
    @ViewBuilder let tools: Tools

    var body: some View {
        WebPageScreen(name, tool: { _ in AnyView(EmptyView()) }, top: { HubCard(heading) { tools } })
    }
}

struct PayrollPage: View {
    var body: some View {
        ToolPage(name: "payroll", heading: "Look it up") {
            HubLink("Every employee’s pay", "What each person was paid, 2018 to 2025. Search by name, title or department.", symbol: "person.text.rectangle.fill", topic: .pay) { NativePayrollExplorerView() }
            HubLink("Authorized salaries", "The base salary the Board set for each position.", symbol: "checkmark.seal.fill", topic: .pay) { NativeAuthorizedSalaryView() }
            HubLink("Raises, 2025 to 2026", "Who received one, and how much.", symbol: "arrow.up.right.circle.fill", topic: .pay) { NativeSalaryRaisesView() }
            HubLink("Overtime and staffing", "How many jobs’ worth of overtime the police work, by rank.", symbol: "clock.badge.exclamationmark", topic: .pay) { OvertimeStaffingView() }
            HubLink("Separation pay", "What the Town owes and pays when people leave.", symbol: "figure.walk.departure", topic: .pay) { SeparationPayView() }
            HubLink("Police pay steps", "How police pay rises with each year of service.", symbol: "stairs", topic: .pay) { PoliceStepScheduleView() }
            HubLink("Purchasing power", "Whether Town pay has kept up with prices since 2018.", symbol: "cart.fill", topic: .pay) { PurchasingPowerView() }
            HubLink("The same job in other towns", "Riverhead’s salaries beside Southampton’s and Southold’s.", symbol: "arrow.left.arrow.right", topic: .pay) { PeerTitlePayView() }
        }
    }
}

struct MeetingsPage: View {
    var body: some View {
        ToolPage(name: "meetings", heading: "Look it up") {
            HubLink("Every meeting and vote", "Each meeting’s resolutions, who voted how, and what they cost.", symbol: "checklist", topic: .board) { TownBoardVotesView() }
        }
    }
}

struct FundsPage: View {
    var body: some View {
        ToolPage(name: "funds", heading: "Look it up") {
            HubLink("Every fund", "One fund’s budget, levy and savings, year by year.", symbol: "building.columns.fill", topic: .finances) { FundDetailExplorerView() }
            HubLink("The budget, line by line", "Every account line: spent, asked for and adopted.", symbol: "list.bullet.rectangle.fill", topic: .budget) { SupplementLineExplorerView() }
        }
    }
}

struct ProgramsPage: View {
    var body: some View {
        ToolPage(name: "programs", heading: "Look it up") {
            HubLink("Pick a year and a service", "Every budget from 2023 to 2027, service by service.", symbol: "square.grid.3x3.fill", topic: .spending) { NativeProgramBudgetView() }
        }
    }
}

struct ComparePage: View {
    var body: some View {
        ToolPage(name: "compare", heading: "Compare for yourself") {
            HubLink("Pick two years", "Every fund’s adopted budget, one year beside another.", symbol: "arrow.left.arrow.right.square.fill", topic: .finances) { NativeBudgetCompareView() }
        }
    }
}

struct WorkforcePage: View {
    var body: some View {
        ToolPage(name: "workforce-by-title", heading: "Look it up") {
            HubLink("Jobs by title", "How many people hold each job title, 2022 to 2025.", symbol: "person.3.fill", topic: .pay) { WorkforceByTitleView() }
        }
    }
}

struct OutliersPage: View {
    var body: some View {
        ToolPage(name: "outliers", heading: "Look it up") {
            HubLink("Unusual budget swings", "Every fund against its own budget the year before.", symbol: "exclamationmark.triangle.fill", topic: .spending) { NativeOutlierWatchView() }
        }
    }
}
