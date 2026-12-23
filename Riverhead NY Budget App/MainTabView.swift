//
//  MainTabView.swift
//  Riverhead NY Budget App
//
//  Root tab container. Referenced by RootView.
//  All stores flow in from Riverhead_NYApp via environment injection:
//    - RBBudgetStore         (@Observable  → .environment)
//    - RBCivicToolkitStore   (ObservableObject → .environmentObject)
//    - RBSixSigmaStore       (ObservableObject → .environmentObject)
//
//  Swift 5 language mode • iOS 26+
//
//  Bars are deliberately left unstyled. On iOS 26 the system draws the tab bar
//  and navigation bar in Liquid Glass; any UIKit appearance proxy set here would
//  replace that material with a flat fill and the app would look like it had
//  never been rebuilt. The previous version of this file did exactly that.
//
//  The bars get their material from the SDK because nothing overrides them any
//  more, which is the whole Liquid Glass adoption. .glassEffect and
//  .tabBarMinimizeBehavior were tried and then removed: they were written
//  without an SDK to check them against, and an unverifiable API call is not
//  worth the build.
//
//  The two tab-placement modifiers below are the exception, and they earn it:
//  both were read out of the iOS 27.2 SDK's SwiftUI.swiftinterface before they
//  were typed, and both are iOS 18 APIs, so CI's older SDK still contains them.
//

import SwiftUI

@MainActor
struct MainTabView: View {
    private enum AppTab: String, Hashable {
        case home
        case budget
        case discover
        case toolkits
        case more

        var title: String {
            switch self {
            case .home:
                return "Home"
            case .budget:
                return "Budget"
            case .discover:
                return "Civic"
            case .toolkits:
                return "Tools"
            case .more:
                return "More"
            }
        }

        var systemImage: String {
            switch self {
            case .home:
                return "house.fill"
            case .budget:
                return "chart.bar.doc.horizontal"
            case .discover:
                return "sparkle.magnifyingglass"
            case .toolkits:
                return "person.2.badge.gearshape"
            case .more:
                return "ellipsis.circle"
            }
        }
    }

    @AppStorage("Riverhead.selectedTab") private var selectedTabRaw: String = AppTab.home.rawValue
    @Environment(RBBudgetStore.self) private var budgetStore
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    @State private var hasPreparedBudgetData = false
    @State private var isPreparingBudgetData = false

    var body: some View {
        TabView(selection: selectedTab) {
            Tab(AppTab.home.title, systemImage: AppTab.home.systemImage, value: AppTab.home) {
                NavigationStack {
                    HomeView()
                        .pinnedBanner(screen: "Home")
                }
            }

            Tab(AppTab.budget.title, systemImage: AppTab.budget.systemImage, value: AppTab.budget) {
                NavigationStack {
                    RiverheadBudgetHubView()
                        .pinnedBanner(screen: "Budget")
                        .toolbar {
                            ToolbarItem(placement: .topBarTrailing) {
                                Menu {
                                    NavigationLink {
                                        WebContentView(
                                            url: Budget2027Status.url,
                                            title: Budget2027Status.pageTitle
                                        )
                                    } label: {
                                        Label("The 2027 budget", systemImage: "doc.text")
                                    }
                                    NavigationLink {
                                        WebContentView(
                                            url: URL(string: "https://rike4545.github.io/Riverhead-NY-Budget-Web-App/predict-2027/")!,
                                            title: "2027 Prediction"
                                        )
                                    } label: {
                                        Label("2027 Prediction", systemImage: "chart.line.uptrend.xyaxis.circle.fill")
                                    }
                                    NavigationLink {
                                        BudgetLiveParityView()
                                    } label: {
                                        Label("Browse all topics", systemImage: "square.grid.2x2")
                                    }
                                } label: {
                                    Label("More budget topics", systemImage: "line.3.horizontal")
                                }
                            }
                        }
                }
            }

            Tab(AppTab.discover.title, systemImage: AppTab.discover.systemImage, value: AppTab.discover) {
                NavigationStack {
                    CivicImprovementsHubView()
                        .pinnedBanner(screen: "Civic")
                }
            }

            Tab(AppTab.toolkits.title, systemImage: AppTab.toolkits.systemImage, value: AppTab.toolkits) {
                NavigationStack {
                    CivicToolkitsHubView()
                        .pinnedBanner(screen: "Tools")
                }
            }

            Tab(AppTab.more.title, systemImage: AppTab.more.systemImage, value: AppTab.more) {
                NavigationStack {
                    MoreView()
                        .pinnedBanner(screen: "More")
                }
            }
        }
        .tint(RiverheadTheme.accent)
        // iPhone Duo. The inner display is regular in BOTH size classes, which is
        // the one place a sidebar belongs on a phone (Apple, "Prepare your app for
        // iPhone Duo", Tech Talk 111461). .sidebarAdaptable keeps the tab bar in
        // compact width — the outer display, and every non-folding iPhone — and
        // promotes the same five tabs to a sidebar when the device is opened. The
        // website's whole menu is reached from Home and the Budget tab's toolbar,
        // so the extra column is worth real navigation on the larger screen.
        //
        // These are the iOS 18 spellings, deliberately. iOS 27 renames the second
        // one to .defaultTabBarPlacement(_:), but no GitHub Actions runner image
        // ships an iOS 27 SDK yet — the macOS 26 image tops out at Xcode 26.6 and
        // the iOS 26.5 SDK — and a symbol the CI SDK does not contain fails the
        // whole target, availability check or not. Same mechanism, builds today.
        .tabViewStyle(.sidebarAdaptable)
        .defaultAdaptableTabBarPlacement(.sidebar)
        .task {
            await prepareBudgetDataIfNeeded()
        }
        .overlay(alignment: .top) {
            if isPreparingBudgetData {
                startupBanner
                    .padding(.top, 8)
            }
        }
    }

    private var selectedTab: Binding<AppTab> {
        Binding(
            get: { AppTab(rawValue: selectedTabRaw) ?? .home },
            set: { selectedTabRaw = $0.rawValue }
        )
    }

    // A floating pill over scrolling content is the textbook case for Liquid Glass,
    // and .glassEffect(.regular, in: Capsule()) would replace the material, border
    // and shadow below with one call. It is not used here because it was written
    // without an SDK to verify it against; the material version is what shipped
    // before and is known to build. Worth revisiting on a machine with Xcode 26.
    private var startupBanner: some View {
        Label("Loading budget data", systemImage: "arrow.trianglehead.2.clockwise")
            .font(.footnote.weight(.medium))
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(
                reduceTransparency
                ? AnyShapeStyle(RiverheadTheme.Surface.card)
                : AnyShapeStyle(.ultraThinMaterial),
                in: Capsule()
            )
            .overlay(
                Capsule()
                    .strokeBorder(RiverheadTheme.softBorder, lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.12), radius: 10, x: 0, y: 4)
            .accessibilityElement(children: .combine)
            .accessibilityLabel("Loading budget data")
            .accessibilityHint("Budget data is warming up in the background.")
            .accessibilityAddTraits(.updatesFrequently)
    }

    private func prepareBudgetDataIfNeeded() async {
        guard !hasPreparedBudgetData else { return }

        hasPreparedBudgetData = true
        isPreparingBudgetData = true
        await BudgetDataBootstrapper.warmUpAsync()
        budgetStore.refreshFromLoadedData()
        isPreparingBudgetData = false
    }
}

#Preview {
    MainTabView()
        .environmentObject(RBCivicToolkitStore())
        .environmentObject(RBSixSigmaStore())
        .environment(RBBudgetStore())
}
