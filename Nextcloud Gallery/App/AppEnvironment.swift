//
//  AppEnvironment.swift
//  Nextcloud Gallery
//

import Foundation
import Observation

/// One sign-in shared by all scenes. Replace the entire environment at the
/// boundary so even a retained viewer or a suspended task only has old stores.
@MainActor
final class SessionController {
    static let didChange = Notification.Name("GallerySessionDidChange")
    private(set) var current: AppEnvironment?
    private let monitor = NetworkMonitor()

    init() {
        NextcloudConfig.configure()
        let saved = SessionStore.load()
        SessionStorage.discardOrphans(keeping: saved?.account)
        if let saved { activate(saved) }
    }

    func completeLogin(_ credentials: AccountCredentials) {
        SessionStore.save(credentials)
        activate(credentials)
    }

    private func activate(_ credentials: AccountCredentials) {
        current?.invalidate()
        NextcloudClient.registerSession(credentials)
        current = AppEnvironment(credentials: credentials, sessions: self, monitor: monitor)
        NotificationCenter.default.post(name: Self.didChange, object: self)
    }

    fileprivate func signOut(_ environment: AppEnvironment) {
        guard current === environment else { return }
        SessionStore.clear()
        environment.invalidate()
        current = nil
        NotificationCenter.default.post(name: Self.didChange, object: self)
    }
}

/// All windows for this login share the client, caches and warming coordinator.
@Observable
@MainActor
final class AppEnvironment {
    let cacheStore: CacheStore
    let thumbnailStore: ThumbnailStore
    let fullImageStore: FullImageStore
    let zoomLockStore: ZoomLockStore
    private let networkMonitor: NetworkMonitor
    private weak var sessions: SessionController?
    private(set) var client: NextcloudClient?
    private(set) var warmingCoordinator: WarmingCoordinator?
    private var isActive = true

    var credentials: AccountCredentials? { client?.credentials }

    fileprivate init(credentials: AccountCredentials, sessions: SessionController, monitor: NetworkMonitor) {
        self.sessions = sessions
        networkMonitor = monitor
        let client = NextcloudClient(credentials: credentials)
        self.client = client
        let directory = SessionStorage.directory(for: credentials.account)
        cacheStore = CacheStore(modelContainer: CacheSchema.makeContainer(in: directory))
        thumbnailStore = ThumbnailStore(directory: directory)
        fullImageStore = FullImageStore(directory: directory)
        zoomLockStore = ZoomLockStore(account: credentials.account)
        warmingCoordinator = WarmingCoordinator(
            client: client, cacheStore: cacheStore, thumbnailStore: thumbnailStore, monitor: monitor
        )

        Task { [thumbnailStore, fullImageStore] in
            await thumbnailStore.reap(maxBytes: NextcloudConfig.thumbnailCacheBudgetBytes)
            await fullImageStore.reap(maxBytes: NextcloudConfig.fullImageCacheBudgetBytes)
        }
        reconcileWarming()
    }

    func signOut() {
        sessions?.signOut(self)
    }

    fileprivate func invalidate() {
        guard let client else { return }
        warmingCoordinator?.pause()
        warmingCoordinator = nil
        self.client = nil
        client.invalidate()
        thumbnailStore.imageLoader.clearMemory()
        zoomLockStore.invalidate()
        TabsModel.discard(account: client.credentials.account)
        MediaFolder.discard(account: client.credentials.account)
        Task { [thumbnailStore, fullImageStore] in
            await thumbnailStore.clear()
            await fullImageStore.clear()
        }
    }

    /// Wipes the on-device library without signing out. The stores remain
    /// bound to this login even if another window signs out during the wipe.
    func clearLocalCache() async {
        warmingCoordinator?.pause()
        try? await cacheStore.clearAll()
        await thumbnailStore.clear()
        await fullImageStore.clear()
        thumbnailStore.imageLoader.clearMemory()
        reconcileWarming()
    }

    func setActive(_ active: Bool) {
        isActive = active
        reconcileWarming()
    }

    private func reconcileWarming() {
        guard let coordinator = warmingCoordinator else { return }
        if isActive && networkMonitor.isWiFi {
            coordinator.start()
        } else {
            coordinator.pause()
        }
    }
}
