//
//  AdsManager.swift
//  Riverhead NY Budget App
//
//  Google Mobile Ads: banners, and the native card in NativeAds.swift. Gathers consent through Google's User
//  Messaging Platform (the privacy messages set up in AdMob), asks for App
//  Tracking Transparency, then starts the SDK. No ad is requested until UMP
//  says ads may be requested.
//
//  Swift 5 language mode • iOS 26+
//

import AppTrackingTransparency
import GoogleMobileAds
import SwiftUI
import UIKit
import UserMessagingPlatform

@MainActor
@Observable
final class AdsManager {
    static let shared = AdsManager()

    enum AdUnit {
        /// Google's sample banner unit. Debug builds always
        /// use it, so development never requests a live ad.
        static let testBanner = "ca-app-pub-3940256099942544/2435281174"

        /// The app's AdMob banner unit ("Riverhead Budget" banner).
        static let liveBanner = "ca-app-pub-9917450718827221/8780369417"

        /// Fixed 320x50 banner, pinned to the
        /// bottom of each tab's main screen; see `pinnedBanner(screen:)`.
        static var banner: String {
            #if DEBUG
            testBanner
            #else
            liveBanner
            #endif
        }
    }

    /// True once the consent flow allows ads and the SDK has started.
    private(set) var canRequestAds = false {
        didSet {
            if canRequestAds { NativeAdStore.shared.preload() }
        }
    }

    /// True when UMP says a privacy-options entry point is required, such as in
    /// the EEA and UK. The More tab shows its "Privacy choices" row only then.
    private(set) var privacyOptionsRequired = false

    private var isConfiguring = false

    /// Unit tests (hosted in the app) and UI tests (launched with
    /// `-DisableAds`) skip consent and ads, so no consent form or tracking
    /// prompt covers the screens they tap.
    static var isDisabledForTesting: Bool {
        let info = ProcessInfo.processInfo
        return info.environment["XCTestConfigurationFilePath"] != nil
            || info.arguments.contains("-DisableAds")
    }

    private init() {}

    /// Runs the UMP consent flow (showing the consent form if required), then
    /// the ATT prompt, then starts the Mobile Ads SDK. Safe to call repeatedly.
    func configureIfNeeded() {
        guard !canRequestAds, !isConfiguring, !Self.isDisabledForTesting else { return }
        isConfiguring = true

        Task {
            do {
                try await ConsentInformation.shared.requestConsentInfoUpdate(with: RequestParameters())
                try await ConsentForm.loadAndPresentIfRequired(from: nil)
            } catch {
                print("Ads consent flow error: \(error.localizedDescription)")
            }
            privacyOptionsRequired = ConsentInformation.shared.privacyOptionsRequirementStatus == .required

            // ATT runs after the UMP form so the two prompts never stack, and
            // before the SDK starts so the first request can use the IDFA.
            await requestTrackingAuthorizationIfNeeded()

            if ConsentInformation.shared.canRequestAds {
                await AdStartWait.run {
                    _ = await MobileAds.shared.start()
                }
                canRequestAds = true
            }
            isConfiguring = false
        }
    }

    /// Opens UMP's privacy options so the user can change their consent choice.
    func presentPrivacyOptions() async {
        do {
            try await ConsentForm.presentPrivacyOptionsForm(from: nil)
        } catch {
            print("Privacy options error: \(error.localizedDescription)")
        }
        privacyOptionsRequired = ConsentInformation.shared.privacyOptionsRequirementStatus == .required
        canRequestAds = canRequestAds && ConsentInformation.shared.canRequestAds
    }

    /// Presents Apple's App Tracking Transparency prompt once. iOS drops the
    /// prompt unless the app is active, so it waits briefly for that.
    private func requestTrackingAuthorizationIfNeeded() async {
        guard ATTrackingManager.trackingAuthorizationStatus == .notDetermined else { return }
        for _ in 0..<25 where UIApplication.shared.applicationState != .active {
            try? await Task.sleep(for: .milliseconds(200))
        }
        guard UIApplication.shared.applicationState == .active else { return }
        _ = await ATTrackingManager.requestTrackingAuthorization()
    }
}

/// Waits for the Mobile Ads SDK and its mediation adapters to start, but no
/// longer than a few seconds, so the first banner request is not held up by
/// one slow ad network. A start that outlasts the limit keeps running, and
/// slow networks join later requests.
enum AdStartWait {
    static let limit: Duration = .seconds(4)

    static func run(_ operation: @escaping @MainActor () async -> Void) async {
        let (signal, continuation) = AsyncStream.makeStream(of: Void.self)
        Task { @MainActor in
            await operation()
            continuation.finish()
        }
        let timeout = Task {
            try? await Task.sleep(for: Self.limit)
            continuation.finish()
        }
        // The stream carries no values; the loop ends at the first `finish()`.
        for await _ in signal {}
        timeout.cancel()
    }
}
