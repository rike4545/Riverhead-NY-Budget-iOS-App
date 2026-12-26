//
//  Riverhead_NYApp.swift
//  Riverhead NY Budget App
//
//  Compile-safe app entrypoint.
//  Injects:
//    - RBSixSigmaStore as EnvironmentObject (ObservableObject)
//    - RBBudgetStore via Observation environment (if your store is @Observable)
//
//  Swift 6 - iOS 17+
//

import SwiftUI

// Third-party SDKs: Google Mobile Ads, for one pinned banner per tab (see
// Ads/), and Firebase Analytics (see FirebaseBootstrap). Firebase starts at
// launch when GoogleService-Info.plist is in the bundle; the ads SDK starts
// only after Google's consent flow allows it.
@MainActor
private final class RiverheadAppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey : Any]? = nil
    ) -> Bool {
        FirebaseBootstrap.configureIfAvailable()
        return true
    }
}

@main
@MainActor
struct Riverhead_NYApp: App {
    @UIApplicationDelegateAdaptor(RiverheadAppDelegate.self) private var appDelegate

    // Needed for SixSigmaProcessImprovementShiftView (@EnvironmentObject RBSixSigmaStore)
    @StateObject private var sixSigmaStore = RBSixSigmaStore()

    // If RBBudgetStore is @Observable, `.environment(budgetStore)` is correct.
    // If it is ObservableObject, switch this to @StateObject + .environmentObject.
    @State private var budgetStore = RBBudgetStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(sixSigmaStore)
                .environment(budgetStore)
                .task {
                    DataWarmup.start()
                    // Consent form, then the tracking prompt, then the ads SDK.
                    AdsManager.shared.configureIfNeeded()
                }
        }
    }
}
