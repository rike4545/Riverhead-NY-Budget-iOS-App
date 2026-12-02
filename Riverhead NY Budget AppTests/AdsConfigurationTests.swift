import Foundation
import Testing
@testable import Riverhead_NY_Budget_App

/// Pins the AdMob setup: banners only, Google's test unit in Debug, the app's
/// own IDs in Release, and the app ID present in Info.plist.
@MainActor
struct AdsConfigurationTests {
    @Test func debugBuildsUseGoogleTestBanner() {
        #if DEBUG
        #expect(AdsManager.AdUnit.banner == "ca-app-pub-3940256099942544/2435281174")
        #else
        #expect(AdsManager.AdUnit.banner == "ca-app-pub-9917450718827221/8780369417")
        #endif
    }

    @Test func liveBannerIsTheRiverheadUnit() {
        #expect(AdsManager.AdUnit.liveBanner == "ca-app-pub-9917450718827221/8780369417")
    }

    @Test func infoPlistCarriesTheAdMobAppID() {
        let appID = Bundle.main.object(forInfoDictionaryKey: "GADApplicationIdentifier") as? String
        #expect(appID == "ca-app-pub-9917450718827221~2743419962")
    }

    @Test func infoPlistListsGoogleSKAdNetworkIDs() {
        let items = Bundle.main.object(forInfoDictionaryKey: "SKAdNetworkItems") as? [[String: String]] ?? []
        #expect(items.count == 50)
        #expect(items.contains { $0["SKAdNetworkIdentifier"] == "cstr6suwn9.skadnetwork" })
    }

    @Test func hostedTestsNeverStartTheAdsFlow() {
        #expect(AdsManager.isDisabledForTesting)
    }
}
