# Google Play submission for Paperless Go 1.6.0

Track submission in [#13](https://github.com/ventouxlabs/paperless-go/issues/13). GitHub publication and Play review are separate.

## Before the first upload

- [ ] Confirm the organization account and package `com.ventouxlabs.paperlessgo` in Play Console.
- [ ] Configure Play App Signing with the existing release key. In App integrity, verify the **app signing** SHA-256 fingerprint against the [release workflow](../.github/workflows/release.yml) before upload. Stop on a mismatch. The upload certificate alone is insufficient.
- [ ] Select `app-release.aab` from [v1.6.0](https://github.com/ventouxlabs/paperless-go/releases/tag/v1.6.0). Confirm version code 23 is unused. Codes 231–233 belong to F-Droid.

## Review and submit

- [ ] Check [listing copy](listing.md), [images](upload/) and [release notes](release-notes.md). Confirm that screenshots contain only sample data.
- [ ] Verify the [published policy](https://ventouxlabs.github.io/paperless-go/privacy-policy.html), complete [data safety review](data-safety.md) and answer the content rating questionnaire.
- [ ] Test [reviewer access](app-access-instructions.md) on a clean install. Enter credentials privately in Console and keep the demo available throughout review.
- [ ] Submit and record the date, version code and review status in #13. Close the parent [#4](https://github.com/ventouxlabs/paperless-go/issues/4) after the submission criteria are met.
