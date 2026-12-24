# Google Play submission for Paperless Go

Track submission in [#13](https://github.com/ventouxlabs/paperless-go/issues/13). GitHub publication and Play review are separate.

## Preflight on 21 December 2026

**Hold submission until reviewer access works.** The demo server
is intentionally offline. Before submitting to Play, restart it or
replace the URL in the [review instructions](app-access-instructions.md).
Verify the complete login and upload flow on a clean install.

The GitHub v1.6.0 bundle passed bundletool validation. Its manifest reports
`com.ventouxlabs.paperlessgo`, version code 23, minimum SDK 24 and target
SDK 36. The bundle and APK signing certificate fingerprints matched each
other. Play Console enrollment and the Play app signing key still need
independent confirmation.

Run `sha256sum app-release.aab` on the downloaded bundle. The v1.6.0
digest is `d249327de083006ef873426741a0f2e7e1736fab1a37a18c84fac4ba666dd43f`.

## Before the first upload

- [ ] Confirm the organization account and package `com.ventouxlabs.paperlessgo` in Play Console.
- [ ] Configure Play App Signing with the existing release key. In App integrity, verify the **app signing** SHA-256 fingerprint against the [release workflow](../.github/workflows/release.yml) before upload. Stop on a mismatch. The upload certificate alone is insufficient.
- [ ] Select `app-release.aab` from the [latest release](https://github.com/ventouxlabs/paperless-go/releases/latest) and confirm that its version code is unused in Play Console. Three-digit codes such as 251–253 belong to F-Droid.

## Review and submit

- [ ] Upload the [video](youtube.md) to YouTube, then check [listing copy](listing.md), [images](upload/) and [release notes](release-notes.md). Use a release that contains #140, which the inbox screenshot shows.
- [ ] Verify the [published policy](https://ventouxlabs.github.io/paperless-go/privacy-policy.html), complete [data safety review](data-safety.md) and answer the content rating questionnaire.
- [ ] Test [reviewer access](app-access-instructions.md) on a clean install. Enter credentials privately in Console and maintain access continuously, including between updates. See [Google’s sign-in requirements](https://support.google.com/googleplay/android-developer/answer/15748846?hl=en).
- [ ] Submit and record the date, version code and review status in #13. Close the parent [#4](https://github.com/ventouxlabs/paperless-go/issues/4) after the submission criteria are met.
