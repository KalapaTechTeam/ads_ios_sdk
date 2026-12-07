//
//  DemoSettings.swift
//  KalapaAdsDemo
//
//  Created by thachlh on 26/10/26.
//

import Foundation
import KalapaAdsSDK

/// What the tester types on the Settings screen, kept on the device.
/// An empty mini-app field means "not provided": the SDK leaves it out of the URL.
struct DemoSettings {
    /// Native ad units. The Native screen's placements use them in turn, so ad units serving different
    /// templates show side by side; the SwiftUI screen uses the first.
    var nativeAdUnitIds: [String]
    var userId: String?
    var fullName: String?
    var phoneNumber: String?
    var amount: String?
    var period: String?
    /// The demo's own default for `AdsSession.openMiniApp`, which always needs a URL. UAT, so tests never
    /// create a real lead.
    var miniAppURL: String?
    /// Click signing for the native placements and `openMiniApp`; both empty means no attribution.
    var attributionSource: String?
    var attributionKey: String?
    /// Ads server; empty uses the SDK's default (production). Type the UAT URL to test UAT.
    var baseUrl: String?
    /// Ads per load and load timeout in seconds; empty uses the SDK's defaults (10, 15).
    var count: String?
    var timeout: String?

    var adsConfig: AdsConfig {
        AdsConfig(
            userId: userId,
            fullName: fullName,
            phoneNumber: phoneNumber,
            // Typed as text; something that is not a whole number is not passed at all.
            amount: amount.flatMap { Int64($0) },
            period: period,
            baseUrl: baseUrl.flatMap(URL.init(string:)) ?? AdsConfig().baseUrl,
            count: count.flatMap { Int($0) } ?? AdsConfig().count,
            timeout: timeout.flatMap { TimeInterval($0) } ?? AdsConfig().timeout,
            logHandler: { level, action, screenId, data, _ in
                print("[KalapaAds] \(level.stringValue) \(action) @\(screenId) \(data)")
            }
        )
    }

    /// Sent as typed, so a wrong source or an empty key shows the SDK's warning.
    var clickAttribution: ClickAttribution? {
        guard attributionSource != nil || attributionKey != nil else { return nil }
        return ClickAttribution(source: attributionSource ?? "", signingKey: attributionKey ?? "")
    }

    private static let defaults = DemoSettings(
        nativeAdUnitIds: [
            "be9abee4-ed55-4557-b9d4-a70ecbc1c6de", // promo and product cards
            "b1a8a5f3-8cb0-4463-a69b-366ce610b255", // strips
        ],
        userId: "001094018640",
        fullName: "Someone",
        phoneNumber: "0965234589",
        amount: "50000000",
        period: "12",
        miniAppURL: "https://uat.moneyiq.vn/mini-app",
        // The shared test fixtures' pair, not a partner's: MoneyIQ does not accept this signature.
        attributionSource: "test-partner",
        attributionKey: "kalapa-test-signing-key-do-not-use",
        baseUrl: nil,
        count: nil,
        timeout: nil
    )

    private enum Key {
        static let nativeAdUnitIds = "demo.adUnitIds"
        static let userId = "demo.userId"
        static let fullName = "demo.fullName"
        static let phoneNumber = "demo.phoneNumber"
        static let amount = "demo.amount"
        static let period = "demo.period"
        static let miniAppURL = "demo.miniAppURL"
        static let attributionSource = "demo.attributionSource"
        static let attributionKey = "demo.attributionKey"
        static let baseUrl = "demo.baseUrl"
        static let count = "demo.count"
        static let timeout = "demo.timeout"
    }

    /// Ad unit ids typed as a list, separated by commas, spaces or new lines.
    static func adUnitIds(from text: String) -> [String] {
        text.split { $0 == "," || $0.isWhitespace }.map(String.init)
    }

    static var current: DemoSettings {
        get {
            let store = UserDefaults.standard
            // A missing key falls back to the default; a stored empty string stays "not provided".
            func value(_ key: String, _ fallback: String?) -> String? {
                let stored = store.string(forKey: key) ?? fallback ?? ""
                return stored.isEmpty ? nil : stored
            }
            return DemoSettings(
                nativeAdUnitIds: value(Key.nativeAdUnitIds, nil).map(adUnitIds).flatMap { $0.isEmpty ? nil : $0 } ?? defaults.nativeAdUnitIds,
                userId: value(Key.userId, defaults.userId),
                fullName: value(Key.fullName, defaults.fullName),
                phoneNumber: value(Key.phoneNumber, defaults.phoneNumber),
                amount: value(Key.amount, defaults.amount),
                period: value(Key.period, defaults.period),
                miniAppURL: value(Key.miniAppURL, defaults.miniAppURL),
                attributionSource: value(Key.attributionSource, defaults.attributionSource),
                attributionKey: value(Key.attributionKey, defaults.attributionKey),
                baseUrl: value(Key.baseUrl, defaults.baseUrl),
                count: value(Key.count, defaults.count),
                timeout: value(Key.timeout, defaults.timeout)
            )
        }
        set {
            let store = UserDefaults.standard
            store.set(newValue.nativeAdUnitIds.joined(separator: ", "), forKey: Key.nativeAdUnitIds)
            store.set(newValue.userId ?? "", forKey: Key.userId)
            store.set(newValue.fullName ?? "", forKey: Key.fullName)
            store.set(newValue.phoneNumber ?? "", forKey: Key.phoneNumber)
            store.set(newValue.amount ?? "", forKey: Key.amount)
            store.set(newValue.period ?? "", forKey: Key.period)
            store.set(newValue.miniAppURL ?? "", forKey: Key.miniAppURL)
            store.set(newValue.attributionSource ?? "", forKey: Key.attributionSource)
            store.set(newValue.attributionKey ?? "", forKey: Key.attributionKey)
            store.set(newValue.baseUrl ?? "", forKey: Key.baseUrl)
            store.set(newValue.count ?? "", forKey: Key.count)
            store.set(newValue.timeout ?? "", forKey: Key.timeout)
        }
    }
}
