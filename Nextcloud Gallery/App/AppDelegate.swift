//
//  AppDelegate.swift
//  Nextcloud Gallery
//
//  UIKit entry point. Owns the app-wide ``SessionController`` (shared across
//  scenes so the caches, client, and warming crawl are one per process).
//

import UIKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    let sessions = SessionController()

    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        true
    }

    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
    }

    /// Reaches the shared environment from anywhere (scene delegate, etc.).
    static var shared: AppDelegate {
        // Force-unwrapped: the app delegate always exists for a UIKit app.
        UIApplication.shared.delegate as! AppDelegate
    }
}
