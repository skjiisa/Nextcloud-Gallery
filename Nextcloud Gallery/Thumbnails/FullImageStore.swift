//
//  FullImageStore.swift
//  Nextcloud Gallery
//
//  Disk cache for full-resolution photo files (viewer zoom + save to Photos).
//

import Foundation

/// Downloads and caches original photo files on disk, coalescing concurrent
/// requests. Shared by the viewer (full-res display) and the Photos saver so a
/// photo is only downloaded once.
actor FullImageStore {
    private let directory: URL
    private var inFlight: [String: Task<URL, Error>] = [:]

    init(directory: URL) {
        var base = directory.appending(path: "FullImages", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: base, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try? base.setResourceValues(values)
        self.directory = base
    }

    /// Returns a local file URL for the original file, downloading if needed.
    func load(
        ocId: String,
        etag: String,
        fileName: String,
        serverPath: String,
        client: NextcloudClient,
        queue: DispatchQueue = .main
    ) async throws -> URL {
        try Task.checkCancellation()
        let safeEtag = etag.replacing("/", with: "-").replacing("\"", with: "")
        let ext = URL(filePath: fileName).pathExtension
        let name = ext.isEmpty ? "\(ocId)_\(safeEtag)" : "\(ocId)_\(safeEtag).\(ext)"
        let url = directory.appending(component: name)

        if FileManager.default.fileExists(atPath: url.path) { return url }
        if let existing = inFlight[name] { return try await existing.value }

        let task = Task<URL, Error> {
            // A cancelled NextcloudKit request can still finish writing. Publish
            // only completed downloads and discard any late temporary file.
            let temporary = directory.appending(component: UUID().uuidString)
            defer { try? FileManager.default.removeItem(at: temporary) }
            try Task.checkCancellation()
            try await client.downloadFile(serverPath: serverPath, toPath: temporary.path, queue: queue)
            try Task.checkCancellation()
            try FileManager.default.moveItem(at: temporary, to: url)
            return url
        }
        inFlight[name] = task
        do {
            let result = try await task.value
            inFlight[name] = nil
            return result
        } catch {
            inFlight[name] = nil
            throw error
        }
    }

    /// Evicts oldest original files to keep the cache under a size budget.
    func reap(maxBytes: Int) {
        DiskCacheReaper.reap(directory: directory, maxBytes: maxBytes)
    }

    /// Deletes every cached original file, cancelling any in-flight downloads so
    /// they can't re-create files behind the wipe.
    func clear() {
        for task in inFlight.values { task.cancel() }
        inFlight.removeAll()
        DiskCacheReaper.clear(directory: directory)
    }
}
