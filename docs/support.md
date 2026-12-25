# Nextcloud Gallery support

## I can't sign in

Open Nextcloud in a browser on the same device. If that fails too, check your network and ask your server administrator to confirm the address and your account access.

In Gallery, enter the base address of your Nextcloud installation, including any installation subfolder. Leave off the path to an individual file or shared folder. Tap **Sign In** and grant access on the server's page.

If you closed the page early, tap **Reopen Sign-In Page**. If the request expired, start a new sign-in. If your server keeps rejecting an existing session, use **Settings → Sign Out** and sign in again. Signing out closes the session in all Gallery windows and resets your tabs and media folder.

## My gallery is empty or missing photos

1. Open **Settings → Media Folder**. Navigate into the folder that contains your photos and tap **Choose**. The picker shows folders only.
2. Open **Gallery** from Home. In the filter menu, turn off **Favorites** and **Zoom Locked**. When both are on, a photo must match both to appear.
3. If you see a loading error, check your connection and tap **Retry**. You can also use **Browse** to check a specific subfolder.

If photos, albums, or tags are still missing, check what the same account can see in Nextcloud on the web. Your server administrator can check the available apps and permissions.

## How do I save a photo?

Open the photo and tap the down arrow. If the controls are hidden, tap the photo once. Allow Gallery to add to Photos when prompted. If you previously declined, check Gallery's Photos permission in device Settings. Browsing does not require Photos access.

## How do I free up space?

In Gallery, choose **Settings → Clear Local Cache → Clear Cache**. This removes cached listings, thumbnails, and downloaded originals. You stay signed in, and the app can download them again. Files on Nextcloud and copies you saved to Photos are unaffected.

See the [privacy policy](../Nextcloud%20Gallery/Settings/PrivacyPolicy.md) for details about local storage and server access.

## Report a problem

Search [GitHub Issues](https://github.com/skjiisa/Nextcloud-Gallery/issues) for an existing report. If you open a new one, include your app version or commit, device model, operating system version, steps to reproduce, and what you expected and saw.

Issues are public. Omit passwords, tokens, server addresses, usernames, and private photos. Check screenshots and logs for sensitive details before attaching them.
