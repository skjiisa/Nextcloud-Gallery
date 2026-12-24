//
//  NextcloudClient.swift
//  Nextcloud Gallery
//
//  The single point of contact with NextcloudKit. Everything else in the app
//  talks to the server through this type, so a future change to NextcloudKit
//  (or its `shared` singleton, which only exists under Swift < 6 language mode)
//  is contained here.
//

import Foundation
import NextcloudKit
import Alamofire

/// A configured, per-account gateway to the Nextcloud server.
///
/// `nonisolated` (the project defaults to `@MainActor` isolation) so it can be
/// called from background actors — the warming crawler and thumbnail pipeline.
/// Only main-actor UI callbacks read the session validity flag.
nonisolated final class NextcloudClient: Sendable {
    let credentials: AccountCredentials
    @MainActor private(set) var isValid = true
    let davSession = URLSession(configuration: .ephemeral)

    @MainActor func invalidate() {
        isValid = false
        davSession.invalidateAndCancel()
        Self.removeSession(credentials.account)
    }

    init(credentials: AccountCredentials) {
        self.credentials = credentials
    }

    /// The WebDAV path of this account's Files root.
    var filesRootPath: String {
        WebDAVPath.filesRoot(urlBase: credentials.urlBase, userId: credentials.userId)
    }

    // MARK: - Listing

    /// Lists the immediate children of a folder (depth 1). The folder itself is
    /// dropped from the result. Pass a background `queue` for proactive crawling
    /// so PROPFIND parsing doesn't run on the main thread.
    func listFolder(
        at path: String,
        queue: DispatchQueue = .main
    ) async throws -> [NKFile] {
        let options = NKRequestOptions(queue: queue)
        let result = await NextcloudKit.shared.readFileOrFolderAsync(
            serverUrlFileName: path,
            depth: "1",
            account: credentials.account,
            options: options
        )
        guard result.error == .success else { throw GalleryError(result.error) }
        // Even an empty folder includes itself. A proxy login page can arrive
        // as HTTP 200 and be decoded by NextcloudKit as an empty list.
        guard var files = result.files, !files.isEmpty else { throw GalleryError.invalidResponse }

        // The first element is the folder itself; remove it by matching its path,
        // falling back to dropping the first entry.
        let target = WebDAVPath.normalized(path)
        if let index = files.firstIndex(where: {
            WebDAVPath.normalized($0.serverUrl + "/" + $0.fileName) == target
        }) {
            files.remove(at: index)
        } else {
            files.removeFirst()
        }
        return files
    }

    // MARK: - Media search

    /// Recursively searches a folder's subtree for image files, newest first, and
    /// returns the raw server entries. Mirrors the official app's gallery tab: a
    /// WebDAV SEARCH scoped to the folder with `depth: infinity`, ordered by last
    /// modified descending. Pass a background `queue` so XML parsing stays off the
    /// main thread.
    func searchMedia(
        under folderPath: String,
        limit: Int = NextcloudConfig.mediaSearchLimit,
        queue: DispatchQueue = .main
    ) async throws -> [NKFile] {
        // The SEARCH endpoint lives at `urlBase + "/remote.php/dav"`; the scope
        // `href` is the DAV-root-relative path, i.e. "/files/<userId>/<subpath>".
        let root = WebDAVPath.normalized(filesRootPath)
        let normalized = WebDAVPath.normalized(folderPath)
        let subPath = normalized.hasPrefix(root) ? String(normalized.dropFirst(root.count)) : ""
        let href = Self.xmlEscaped("/files/" + credentials.userId + subPath)

        let body = """
        <?xml version="1.0"?>
        <d:searchrequest xmlns:d="DAV:" xmlns:oc="http://owncloud.org/ns" xmlns:nc="http://nextcloud.org/ns">
        <d:basicsearch>
        <d:select>
            <d:prop>
        \(NKProperties.properties(createProperties: nil))
            </d:prop>
        </d:select>
        <d:from>
            <d:scope>
                <d:href>\(href)</d:href>
                <d:depth>infinity</d:depth>
            </d:scope>
        </d:from>
        <d:orderby>
            <d:order>
                <d:prop><d:getlastmodified/></d:prop>
                <d:descending/>
            </d:order>
            <d:order>
                <d:prop><d:displayname/></d:prop>
                <d:descending/>
            </d:order>
        </d:orderby>
        <d:where>
            <d:like>
                <d:prop><d:getcontenttype/></d:prop>
                <d:literal>image/%</d:literal>
            </d:like>
        </d:where>
        <d:limit>
            <d:nresults>\(limit)</d:nresults>
        </d:limit>
        </d:basicsearch>
        </d:searchrequest>
        """

        let options = NKRequestOptions(queue: queue)
        let result = await NextcloudKit.shared.searchBodyRequestAsync(
            serverUrl: credentials.urlBase,
            requestBody: body,
            showHiddenFiles: false,
            account: credentials.account,
            options: options
        )
        guard result.error == .success else { throw GalleryError(result.error) }
        return try Self.checkedListing(result.files, response: result.responseData)
    }

    /// SEARCH and Favorites REPORT can legitimately be empty. NextcloudKit also
    /// returns [] for a proxy's HTML page. Don't replace good results (or prune
    /// cached photos) without a DAV response.
    static func checkedListing(_ files: [NKFile]?, response: AFDataResponse<Data>?) throws -> [NKFile] {
        guard let files else { throw GalleryError.invalidResponse }
        if files.isEmpty {
            guard let data = response?.data, DAVResponse.isMultistatus(data) else {
                throw GalleryError.invalidResponse
            }
        }
        return files
    }

    /// Minimal XML text escaping for a path interpolated into the SEARCH body.
    private static func xmlEscaped(_ string: String) -> String {
        string
            .replacingOccurrences(of: "&", with: "&amp;")
            .replacingOccurrences(of: "<", with: "&lt;")
            .replacingOccurrences(of: ">", with: "&gt;")
    }

    // MARK: - Thumbnails

    /// Downloads a server preview for an item and returns the JPEG bytes. Only
    /// valid for items whose `hasPreview` is true. Uses NextcloudKit's default
    /// `crop: 1` — which on Nextcloud means *keep aspect ratio* (the preview fits
    /// within `pixels`, it is not square-cropped), so callers can show it either
    /// cropped (`scaledToFill`) or letterboxed (`scaledToFit`) client-side.
    func downloadPreview(
        fileId: String,
        etag: String,
        pixels: Int,
        queue: DispatchQueue = .main
    ) async throws -> Data {
        let options = NKRequestOptions(queue: queue)
        let result = await NextcloudKit.shared.downloadPreviewAsync(
            fileId: fileId,
            width: pixels,
            height: pixels,
            etag: etag,
            account: credentials.account,
            options: options
        )
        guard result.error == .success else { throw GalleryError(result.error) }
        guard let data = result.responseData?.data else { throw GalleryError.noData }
        return data
    }

    // MARK: - Full file download

    /// Downloads the original file to a local path (creates intermediate dirs and
    /// replaces any existing file).
    func downloadFile(
        serverPath: String,
        toPath localPath: String,
        queue: DispatchQueue = .main
    ) async throws {
        let options = NKRequestOptions(queue: queue)
        let result = await NextcloudKit.shared.downloadAsync(
            serverUrlFileName: serverPath,
            fileNameLocalPath: localPath,
            account: credentials.account,
            options: options
        )
        guard result.nkError == .success else { throw GalleryError(result.nkError) }
    }

    // MARK: - Login flow v2

    /// Step 1 of web login: ask the server for a login URL + poll token.
    static func beginLogin(serverURL: String) async throws -> (login: URL, endpoint: String, token: String) {
        let options = NKRequestOptions(customUserAgent: NextcloudConfig.userAgent)
        do {
            let result = try await NextcloudKit.shared.getLoginFlowV2(serverUrl: serverURL, options: options)
            // The SDK also accepts relative URLs, which Safari can't present.
            guard isWebURL(result.login), isWebURL(result.endpoint), !result.token.isEmpty else {
                throw GalleryError.invalidResponse
            }
            return (login: result.login, endpoint: result.endpoint.absoluteString, token: result.token)
        } catch let error as NKError {
            throw GalleryError(error)
        }
    }

    private static func isWebURL(_ url: URL) -> Bool {
        guard let scheme = url.scheme?.lowercased(), let host = url.host, !host.isEmpty else { return false }
        return scheme == "https" || scheme == "http"
    }

    /// Step 2 of web login: one poll attempt. Returns the granted credentials
    /// once approved. Only HTTP 404 means the grant is still pending.
    static func pollLogin(
        token: String,
        endpoint: String
    ) async throws -> (server: String, loginName: String, appPassword: String)? {
        let options = NKRequestOptions(customUserAgent: NextcloudConfig.userAgent)
        let result = await NextcloudKit.shared.getLoginFlowV2PollAsync(
            token: token,
            endpoint: endpoint,
            options: options
        )
        if result.responseData?.response?.statusCode == 404 { return nil }
        guard result.error == .success else { throw GalleryError(result.error) }
        guard let server = result.server, let url = URL(string: server), isWebURL(url),
              let loginName = result.loginName, !loginName.isEmpty,
              let appPassword = result.appPassword, !appPassword.isEmpty
        else { throw GalleryError.invalidResponse }
        return (server: server, loginName: loginName, appPassword: appPassword)
    }

    // MARK: - Session lifecycle

    /// Registers (or updates) the NextcloudKit session for an account. Idempotent.
    static func registerSession(_ credentials: AccountCredentials) {
        NextcloudKit.shared.appendSession(
            account: credentials.account,
            urlBase: credentials.urlBase,
            user: credentials.user,
            userId: credentials.userId,
            password: credentials.appPassword,
            userAgent: NextcloudConfig.userAgent,
            httpMaximumConnectionsPerHost: NextcloudConfig.httpMaximumConnectionsPerHost,
            groupIdentifier: NextcloudConfig.groupIdentifier
        )
    }

    /// Fetches the canonical user id for an account and updates the session with it.
    /// Returns the resolved user id (the login name may differ from the user id).
    static func resolveUserId(account: String, fallback: String) async throws -> String {
        let result = await NextcloudKit.shared.getUserProfileAsync(account: account)
        guard result.error == .success, let profile = result.userProfile else {
            throw GalleryError(result.error)
        }
        // NKUserProfile is a non-Sendable class — extract the value immediately.
        let userId = profile.userId
        NextcloudKit.shared.updateSession(account: account, userId: userId)
        return userId.isEmpty ? fallback : userId
    }

    /// Tears down a NextcloudKit session (used on sign out).
    static func removeSession(_ account: String) {
        let sessions = NextcloudKit.shared.nkCommonInstance.nksessions
        guard let session = sessions.session(forAccount: account) else { return }
        // Cookie cleanup looks up the registered session, so it must run first.
        NextcloudKit.shared.deleteCookieStorageForAccount(account)
        sessions.remove(account: account)
        session.sessionData.session.invalidateAndCancel()
        session.sessionDataNoCache.session.invalidateAndCancel()
        session.sessionDownloadBackground.invalidateAndCancel()
        session.sessionUploadBackground.invalidateAndCancel()
        session.sessionUploadBackgroundWWan.invalidateAndCancel()
    }
}

/// Only needed for ambiguous empty listings. Avoid parsing large galleries twice.
private nonisolated final class DAVResponse: NSObject, XMLParserDelegate {
    private var validRoot: Bool?

    static func isMultistatus(_ data: Data) -> Bool {
        let parser = XMLParser(data: data)
        parser.shouldProcessNamespaces = true
        let delegate = DAVResponse()
        parser.delegate = delegate
        return parser.parse() && delegate.validRoot == true
    }

    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?,
                qualifiedName qName: String?, attributes attributeDict: [String: String]) {
        if validRoot == nil {
            validRoot = elementName == "multistatus" && namespaceURI == "DAV:"
        }
    }
}
