# Google Play submission for Paperless Go

Track submission in [#13](https://github.com/ventouxlabs/paperless-go/issues/13). GitHub publication and Play review are separate.

## Preflight on 21 December 2026

**Reviewer access:** the demo server has been back online since 25 December.
API sign-in, document list, thumbnail, download and search worked from the
internet. On 29 December a release build of v1.8.0 signed in on a Pixel 8 Pro,
opened and searched documents and uploaded one. Repeat this with the version you
submit, using the [review instructions](app-access-instructions.md).

The GitHub v1.6.0 bundle passed bundletool validation. Its manifest reports
`com.ventouxlabs.paperlessgo`, version code 23, minimum SDK 24 and target
SDK 36. The bundle and APK signing certificate fingerprints matched each
other. Play Console enrollment and the Play app signing key still need
independent confirmation.

These checks were for v1.6.0. Repeat them for the bundle you submit, and compare
`sha256sum app-release.aab` with the digest GitHub shows on its release page.

## Before the first upload

- [ ] Confirm the organization account and package `com.ventouxlabs.paperlessgo` in Play Console.
- [ ] Configure Play App Signing with the existing release key. In App integrity, verify the **app signing** SHA-256 fingerprint against the [release workflow](../.github/workflows/release.yml) before upload. Stop on a mismatch. The upload certificate alone is insufficient.
- [ ] Select `app-release.aab` from the [latest release](https://github.com/ventouxlabs/paperless-go/releases/latest). It must be newer than v1.7.1, because the inbox screenshot shows a fix (#140) that v1.7.1 lacks. Then confirm that its version code is unused in Play Console. Three-digit codes such as 271–273 belong to F-Droid.

## Review and submit

- [ ] Upload the [video](youtube.md) to YouTube, then check [listing copy](listing.md), [images](upload/) and [release notes](release-notes.md).
- [ ] Verify the [published policy](https://ventouxlabs.github.io/paperless-go/privacy-policy.html), complete [data safety review](data-safety.md) and answer the content rating questionnaire.
- [ ] Test [reviewer access](app-access-instructions.md) on a clean install. Enter credentials privately in Console and maintain access continuously, including between updates. See [Google’s sign-in requirements](https://support.google.com/googleplay/android-developer/answer/15748846?hl=en).
- [ ] Submit and record the date, version code and review status in #13. Close the parent [#4](https://github.com/ventouxlabs/paperless-go/issues/4) after the submission criteria are met.
