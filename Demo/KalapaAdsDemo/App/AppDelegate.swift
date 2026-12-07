//
//  AppDelegate.swift
//  KalapaAdsDemo
//
//  Created by thachlh on 12/10/26.
//

import UIKit
import KalapaAdsSDK

/// The app's ads session, held by the app as the SDK requires. Settings changes replace it,
/// the way a host closes the session on logout and starts a new one for the next user.
@MainActor
enum DemoAds {
    /// Every new session reports `openMiniApp` events to `DemoNotifications`.
    static var session: AdsSession! {
        didSet { session?.miniAppListener = DemoNotifications.shared }
    }
}

@main
class AppDelegate: UIResponder, UIApplicationDelegate {

    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        do {
            DemoAds.session = try KalapaAds.start(DemoSettings.current.adsConfig)
        } catch {
            fatalError("Kalapa Ads config rejected: \(error)")
        }
        DemoNotifications.shared.install()
        return true
    }

    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }
}

