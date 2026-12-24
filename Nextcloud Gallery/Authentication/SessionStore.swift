//
//  SessionStore.swift
//  Nextcloud Gallery
//
//  Keychain-backed persistence for the signed-in account.
//

import Foundation
import Security

/// Stores ``AccountCredentials`` (which include the app password) in the Keychain
/// as a single JSON blob. The Keychain is the right home because the payload is
/// secret; storing it whole avoids splitting secret/non-secret fields.
nonisolated enum SessionStore {
    private static let service = "app.lyons.Nextcloud-Gallery.credentials"
    private static let account = "primary"

    private static let signedOutKey = "session.signedOut"

    /// Persists the credentials, replacing any existing entry.
    static func save(_ credentials: AccountCredentials) {
        guard let data = try? JSONEncoder().encode(credentials) else { return }

        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        let attributes: [String: Any] = [
            kSecValueData as String: data,
            kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlock
        ]

        var status = SecItemUpdate(query as CFDictionary, attributes as CFDictionary)
        if status == errSecItemNotFound {
            var insert = query
            insert.merge(attributes) { _, new in new }
            status = SecItemAdd(insert as CFDictionary, nil)
        }
        // A failed replacement must never restore the previous login.
        UserDefaults.standard.set(status != errSecSuccess, forKey: signedOutKey)
    }

    /// Loads the persisted credentials, if any.
    static func load() -> AccountCredentials? {
        guard !UserDefaults.standard.bool(forKey: signedOutKey) else { return nil }
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account,
            kSecReturnData as String: true,
            kSecMatchLimit as String: kSecMatchLimitOne
        ]
        var item: CFTypeRef?
        guard SecItemCopyMatching(query as CFDictionary, &item) == errSecSuccess,
              let data = item as? Data,
              var credentials = try? JSONDecoder().decode(AccountCredentials.self, from: data)
        else { return nil }
        // Preserve the pre-isolation sign-in, but never adopt its unscoped caches.
        if UUID(uuidString: credentials.account) == nil {
            credentials.account = UUID().uuidString
            save(credentials)
        }
        return credentials
    }

    /// Removes the persisted credentials (used on sign out).
    static func clear() {
        let query: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
        UserDefaults.standard.set(true, forKey: signedOutKey)
        SecItemDelete(query as CFDictionary)
    }
}
