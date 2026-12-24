<p align="center">
  <img src="docs/AppIcon.png" width="128" height="128" alt="Nextcloud Gallery app icon" />
</p>

<h1 align="center">Nextcloud Gallery</h1>

<p align="center">Browse photos from your Nextcloud server on iOS.</p>

## Running the tests

Select Xcode with the iOS 26.5 SDK or later and install a compatible iOS Simulator runtime (26.5 or later). From the repository root, run

```sh
./scripts/test.sh
```

The script creates a temporary iPhone 17 on the newest compatible installed runtime, runs the shared **Nextcloud Gallery** scheme, and deletes that simulator on exit. Extra arguments go to `xcodebuild`. Xcode may need network access to fetch the pinned Swift packages on the first build.

The Swift Testing suite uses synthetic data and needs no Nextcloud account. It covers album refresh ordering and edits, server and WebDAV paths, tab restoration, and zoom-locked thumbnails. To run it in Xcode, choose **Nextcloud Gallery** and press **⌘U** on a fresh simulator. The app hosts the tests, so a previously signed-in simulator could restore its session.
