import Testing
@testable import Nextcloud_Gallery

@MainActor
struct PathTests {
    @Test func serverInputDefaultsToHTTPSAndRetainsPortAndSubpath() {
        let base = LoginFlowController.normalizedServerURL(from: " \ncloud.example:8443/apps/cloud///\t")
        #expect(base == "https://cloud.example:8443/apps/cloud")
        #expect(LoginFlowController.normalizedServerURL(from: "https://cloud.example/") == "https://cloud.example")
    }

    @Test(arguments: ["", "  \n", "https://", "https:///photos", "ftp://cloud.example"])
    func invalidServerInputIsRejected(_ input: String) {
        #expect(LoginFlowController.normalizedServerURL(from: input) == nil)
    }

    @Test func filesRootAndChildrenUseConsistentCacheKeys() {
        let root = WebDAVPath.filesRoot(urlBase: "https://cloud.example/sub///", userId: "gallery")
        #expect(root == "https://cloud.example/sub/remote.php/dav/files/gallery")

        let folder = WebDAVPath.child(of: root + "//", name: "Été & neige")
        #expect(folder == root + "/Été & neige")
        #expect(WebDAVPath.displayName(of: folder + "/") == "Été & neige")
        #expect(WebDAVPath.normalized(folder + "///") == folder)
        #expect(WebDAVPath.child(of: folder + "/", name: "100% #1.jpg") == folder + "/100% #1.jpg")
    }
}
