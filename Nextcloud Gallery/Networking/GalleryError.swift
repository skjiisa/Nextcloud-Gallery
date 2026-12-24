//
//  GalleryError.swift
//  Nextcloud Gallery
//
//  Typed errors surfaced by the networking layer.
//

import Foundation
import NextcloudKit

/// Errors thrown by ``NextcloudClient`` and friends, translated from `NKError`.
nonisolated enum GalleryError: Error, Sendable, Equatable {
    case notAuthorized
    case cancelled
    case noData
    case invalidResponse
    case invalidServerURL
    case loginFailed
    case network(code: Int, description: String)

    init(_ nkError: NKError) {
        switch nkError.kind {
        case .unauthorized:
            self = .notAuthorized
        case .cancelled:
            self = .cancelled
        default:
            self = .network(code: nkError.errorCode, description: nkError.localizedGenericMessage)
        }
    }
}

extension GalleryError {
    /// Login has no existing account to reconnect, and a missing endpoint isn't a missing photo.
    static func loginMessage(for error: Error) -> String {
        guard let error = error as? GalleryError else { return loginFailed.userMessage }
        switch error {
        case .notAuthorized: return "The server rejected this sign-in. Please try again."
        case .network(404, _): return "Couldn't find Nextcloud. Check the server address and try again."
        default: return error.userMessage
        }
    }

    /// A short, user-facing message.
    var userMessage: String {
        switch self {
        case .notAuthorized: "The server rejected your sign-in. If this continues, sign out in Settings and sign in again."
        case .cancelled: "The request was cancelled."
        case .invalidResponse: "The server sent an unexpected response. Try again later."
        case .noData: "The server returned no data."
        case .invalidServerURL: "That doesn't look like a valid server address."
        case .loginFailed: "Sign in failed. Please try again."
        case let .network(code, description):
            description.isEmpty ? "Network error (\(code))." : description
        }
    }
}
