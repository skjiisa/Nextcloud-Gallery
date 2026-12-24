import Foundation
import Testing
@testable import Nextcloud_Gallery

@MainActor
struct GalleryTests {
    @Test func restoredTabKeepsNavigationAndFiltersButDropsViewerState() throws {
        let routes: [BrowseRoute] = [.allAlbums(account: "fixture"), .album(named: "Trip", account: "fixture")]
        let tab = BrowseTab(path: routes, sort: .folderOrder, zoom: .large, aspectFill: false,
                            filter: [.favorites, .zoomLocked])
        tab.viewerTitle = "Lake.jpg"
        #expect(tab.title == "Lake.jpg")

        let data = try JSONEncoder().encode(tab.persisted)
        let restored = BrowseTab(persisted: try JSONDecoder().decode(BrowseTab.Persisted.self, from: data))
        #expect(restored.id == tab.id)
        #expect(restored.path == routes)
        #expect(restored.title == "Trip")
        #expect(restored.filter == [.favorites, .zoomLocked])
        #expect(restored.sort == .folderOrder)
        #expect(restored.zoom == .large)
        #expect(!restored.aspectFill)
    }

    @Test func tabSavedBeforeFiltersRestoresWithoutFiltering() throws {
        let data = Data("""
        {
            "id": "00000000-0000-0000-0000-000000000001",
            "path": [], "sort": "newestFirst", "zoom": 3, "aspectFill": true
        }
        """.utf8)
        let saved = try JSONDecoder().decode(BrowseTab.Persisted.self, from: data)
        #expect(BrowseTab(persisted: saved).filter.isEmpty)
    }

    @Test func lockedTileUsesCropAspectAndRoundsResolutionUpToACacheSize() {
        var lock = ZoomLock(scale: 2, offset: .zero, crop: CGRect(x: 0, y: 0, width: 0.4, height: 0.8))
        #expect(lock.tileAspect(imageAspect: 2) == 1)
        #expect(lock.thumbnailPixels == 1536)

        lock.crop = CGRect(x: 0, y: 0, width: 1, height: 0.1)
        #expect(lock.thumbnailPixels == 2048)
        lock.crop = nil
        #expect(lock.tileAspect(imageAspect: 2) == 2)
        #expect(lock.thumbnailPixels == NextcloudConfig.gridThumbnailPixels)
    }
}
