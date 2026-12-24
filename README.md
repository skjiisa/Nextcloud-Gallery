<p align="center">
  <img src="docs/AppIcon.png" width="128" height="128" alt="Nextcloud Gallery app icon" />
</p>

<h1 align="center">Nextcloud Gallery</h1>

<p align="center">Browse and organize photos on your Nextcloud server from iPhone, iPad, or Apple Vision Pro.</p>

<p align="center">
  <a href="docs/screenshots/gallery.jpg"><img src="docs/screenshots/gallery.jpg" width="30%" alt="Gallery grid showing photos from a trip" /></a>
  <a href="docs/screenshots/viewer.jpg"><img src="docs/screenshots/viewer.jpg" width="30%" alt="Photo viewer with a rowboat photo and a filmstrip" /></a>
  <a href="docs/screenshots/tabs.jpg"><img src="docs/screenshots/tabs.jpg" width="30%" alt="Tab switcher with a photo, two albums, and Home open" /></a>
</p>

## Exploring your library

- Browse one folder at a time or see photos from all its subfolders in a **single grid**. Sort by modification date or folder order.
- Keep a photo open while browsing another album in a **new tab**. Tap the title in the bottom bar to switch tabs.
- Pinch to zoom, frame a detail, then tap the **zoom lock** to remember that view on this device.
- Star favorites, add photos to albums, and assign tags on your server. Save a copy of the original to **Photos**.

## Quick start

You'll need an existing Nextcloud account and your server address. For the iPhone or iPad simulator, use Xcode with the iOS 26.5 SDK or later and a compatible simulator runtime (26.5 or later).

1. Open [Nextcloud Gallery.xcodeproj](Nextcloud%20Gallery.xcodeproj) in Xcode. Let Swift packages resolve, select the **Nextcloud Gallery** scheme and a simulator, then press **⌘R**.
2. Enter your server address and tap **Sign In**. Sign in on the Nextcloud page and grant access.
3. On Home, tap **Set Media Folder**, open the folder that holds your photos, and tap **Choose**.
4. Select **Gallery** for the combined grid or **Browse** to explore the folder tree.

See [Support and troubleshooting](docs/support.md) for connection, browsing, and storage help. The [privacy policy](Nextcloud%20Gallery/Settings/PrivacyPolicy.md) explains what the app stores and sends to your server.

## Running the tests

Select Xcode with the iOS 26.5 SDK or later and install a compatible iOS Simulator runtime (26.5 or later). From the repository root, run

```sh
./scripts/test.sh
```

The script creates a temporary iPhone 17 on the newest compatible installed runtime, runs the shared **Nextcloud Gallery** scheme, and deletes that simulator on exit. Extra arguments go to `xcodebuild`. Xcode may need network access to fetch the pinned Swift packages on the first build.

The Swift Testing suite uses synthetic data and needs no Nextcloud account. It covers album refresh ordering and edits, server and WebDAV paths, tab restoration, and zoom-locked thumbnails. To run it in Xcode, choose **Nextcloud Gallery** and press **⌘U** on a fresh simulator. The app hosts the tests, so a previously signed-in simulator could restore its session.

## License

[GNU General Public License v3.0](LICENSE)
