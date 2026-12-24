//
//  SceneDelegate.swift
//  Nextcloud Gallery
//

import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?
    private var tabs: TabsModel?
    private var snapshotCover: UIView?
    private var sessions: SessionController { AppDelegate.shared.sessions }

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        guard let windowScene = scene as? UIWindowScene else { return }
        window = UIWindow(windowScene: windowScene)
        // Synchronous delivery also handles a sign-out and sign-in in one run
        // loop turn, including windows currently in the background.
        NotificationCenter.default.addObserver(
            self, selector: #selector(sessionChanged(_:)), name: SessionController.didChange, object: sessions
        )
        updateRoot()
        window?.makeKeyAndVisible()
    }

    @objc private func sessionChanged(_ notification: Notification) {
        updateRoot()
    }

    private func updateRoot() {
        guard let window else { return }
        (window.rootViewController as? LoginViewController)?.cancelLogin()
        window.rootViewController?.dismiss(animated: false)
        // Don't crossfade a previous account's gallery or reuse any tab snapshots.
        if let environment = sessions.current, let client = environment.client {
            let tabs = TabsModel(client: client)
            self.tabs = tabs
            window.rootViewController = RootCarouselViewController(environment: environment, tabs: tabs, client: client)
        } else {
            tabs = nil
            window.rootViewController = LoginViewController(sessions: sessions)
        }
    }

    func sceneDidDisconnect(_ scene: UIScene) {
        NotificationCenter.default.removeObserver(self, name: SessionController.didChange, object: sessions)
        (window?.rootViewController as? LoginViewController)?.cancelLogin()
        tabs = nil
        snapshotCover = nil
        window = nil
    }

    func sceneDidBecomeActive(_ scene: UIScene) {
        sessions.current?.setActive(true)
    }

    func sceneWillResignActive(_ scene: UIScene) {
        sessions.current?.setActive(false)
    }

    func sceneDidEnterBackground(_ scene: UIScene) {
        tabs?.save()
        // Another window can sign out while this scene is suspended. Its
        // system switcher snapshot must not retain the old gallery or viewer.
        guard let window, snapshotCover == nil else { return }
        let cover = UIView(frame: window.bounds)
        cover.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        cover.backgroundColor = .systemBackground
        window.addSubview(cover)
        snapshotCover = cover
    }

    func sceneWillEnterForeground(_ scene: UIScene) {
        snapshotCover?.removeFromSuperview()
        snapshotCover = nil
    }
}
