//
//  SessionStorage.swift
//  Nextcloud Gallery
//

import Foundation

/// The Keychain login's opaque UUID is the only way back to its library.
/// Never reuse a directory on a new grant, even for the same username.
nonisolated enum SessionStorage {
    private static let root = URL.applicationSupportDirectory.appending(path: "Libraries", directoryHint: .isDirectory)

    static func directory(for account: String) -> URL {
        var directory = root.appending(component: account, directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? directory.setResourceValues(values)
        return directory
    }

    /// Called once before opening any stores. Take the list synchronously so
    /// deferred deletion can never sweep a new login. Wait until cold launch
    /// to remove old databases, when no SwiftData context can still be using them.
    static func discardOrphans(keeping account: String?) {
        let libraries = (try? FileManager.default.contentsOfDirectory(at: root, includingPropertiesForKeys: nil)) ?? []
        let stale = libraries.filter { $0.lastPathComponent != account }
        Task.detached(priority: .utility) {
            for url in stale { try? FileManager.default.removeItem(at: url) }
            // Pre-isolation caches have no trustworthy owner.
            for name in ["Thumbnails", "FullImages", "default.store", "default.store-shm", "default.store-wal"] {
                try? FileManager.default.removeItem(at: URL.applicationSupportDirectory.appending(path: name))
            }
        }
        let defaults = UserDefaults.standard
        for key in defaults.dictionaryRepresentation().keys {
            if key.hasPrefix("openTabs.") || key.hasPrefix("photoZoomLocks.") || key.hasPrefix("mediaFolder.") {
                if let account, key.hasSuffix("." + account) { continue }
                defaults.removeObject(forKey: key)
            }
        }
    }
}
