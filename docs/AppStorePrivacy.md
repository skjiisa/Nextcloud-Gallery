# App Store privacy review

## Proposed answers for the owner to verify

**Data collection — No. Tracking — No.** These answers assume that the server and sign-in provider are chosen independently by the user and that neither the developer nor a partner receives or retains app data beyond servicing a request in real time. The code has no developer backend, advertising, analytics or crash-reporting integration. There is no tracking domain list to populate.

Gallery sends sign-in and authenticated library requests to the configured service. This includes account and file identifiers, paths, album and tag names, favorites and edits. The server can retain changes and log requests. Gallery also downloads photos and metadata, caches data locally and can add originals to Photos with permission. Those local operations alone do not constitute collection under [Apple’s App Privacy Details](https://developer.apple.com/app-store/app-privacy-details/).

Before submitting, confirm who operates the endpoints and who has access to retained data. Include web sign-in, redirects, server logs, support and any analytics or diagnostics available to the developer. The sign-in page is for authentication, so do not assume Apple’s open-web exception. If the developer or a partner collects data, revise the policy, manifest and answers together. Assess each type, purpose, link to identity and tracking separately.

## Manifest audit

- Gallery uses app-only defaults for tabs, zoom, media folder and new-tab settings (`CA92.1`). `DiskCacheReaper` reads modification dates in the app container to evict old thumbnails and originals (`C617.1`). Server file dates come from Nextcloud. Gallery does not query disk capacity, active keyboards or Apple’s listed boot-time APIs.
- [Apple’s SDK list](https://developer.apple.com/support/third-party-SDK-requirements/) includes Alamofire and SwiftyJSON. The bundled Alamofire 5.12.0 manifest declares elapsed-time measurement (`35F9.1`). SwiftyJSON 5.0.2 declares no required-reason APIs. SwiftyXMLParser 5.6.0 has no matching calls. CodeScanner 2.5.2 resolves for NextcloudKitUI, which Gallery does not link.

**Resolve before submission.** NextcloudKit 7.6.5 has no SDK manifest. Its interceptor and error handling use defaults scoped to Gallery’s bundle ID. Its logger reads log modification dates, and its chunked uploader checks disk capacity. Gallery disables that logger and does not call the uploader. The iOS Release executable still imports the capacity keys. No bundled manifest covers them. Gallery has no user-visible low-space behavior to justify [reason E174.1](https://developer.apple.com/documentation/bundleresources/app-privacy-configuration/nsprivacyaccessedapitypes/nsprivacyaccessedapitypereasons).

[Apple requires SDKs to declare their own use](https://developer.apple.com/documentation/bundleresources/describing-use-of-required-reason-api). The newer NextcloudKit tags checked through 7.8.3 also lack a manifest. Choose an upstream fix or a reviewed package fork that bundles its own manifest and excludes unused capacity checks. Recheck the final archive and Xcode privacy report after dependency changes.

## Publication

Publish [the bundled policy](../Nextcloud%20Gallery/Settings/PrivacyPolicy.md) at a public URL accessible without signing in. Enter that URL in App Store Connect and verify the App Support page offers a working privacy contact. Confirm applicable third-party protections and retention practices under [App Review Guideline 5.1.1](https://developer.apple.com/app-store/review/guidelines/#privacy). Recheck the text against the final sign-out and cache behavior. Keep the source to headings and paragraphs separated by blank lines so the offline copy matches.
