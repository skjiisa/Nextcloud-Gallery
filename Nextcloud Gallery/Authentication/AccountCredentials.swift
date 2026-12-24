//
//  AccountCredentials.swift
//  Nextcloud Gallery
//
//  The persisted identity of the signed-in account.
//

import Foundation

/// Everything needed to talk to a Nextcloud account. Persisted (including the
/// app password) in the Keychain via ``SessionStore``.
///
/// `nonisolated` so it can move freely across actor boundaries as plain data.
nonisolated struct AccountCredentials: Sendable, Codable, Equatable {
    /// Opaque NextcloudKit session key. A new grant gets a fresh namespace,
    /// while restoring the Keychain record keeps the same library across launches.
    var account = UUID().uuidString
    /// Server base URL with no trailing slash, e.g. `https://cloud.example.com`.
    let urlBase: String
    /// The login name the user authenticated with.
    let user: String
    /// The canonical user id (may differ from `user`); used to build WebDAV paths.
    var userId: String
    /// The server-generated app password (acts as the bearer token).
    let appPassword: String
}
