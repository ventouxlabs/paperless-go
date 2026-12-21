# F-Droid metadata

**The build recipe is not in this repo.** It lives upstream in `fdroiddata`:

    metadata/com.ventouxlabs.paperlessgo.nogoogle.yml
    https://gitlab.com/fdroid/fdroiddata

A stale copy of that recipe used to sit here as `com.ventoux.paperlessgo.yml`,
pinned at 1.1.2 and filed under an id that was never published. It was mistaken
for the real thing and edited; deleted so there is one source of truth.

## v1.6.0 verification

The Android version is `1.6.0+23`. Compare the [GitHub tag](https://github.com/ventouxlabs/paperless-go/releases/tag/v1.6.0) with the [GitLab mirror](https://gitlab.com/selector4560/paperless-go/-/tags/v1.6.0). The release workflow pushes the tag after the APK signature check. Verify the mirror job before investigating the upstream recipe.

Check [F-Droid](https://f-droid.org/packages/com.ventouxlabs.paperlessgo.nogoogle/) for codes 231, 232 and 233. If still behind, follow [#77](https://github.com/ventouxlabs/paperless-go/issues/77) and compare the upstream recipe’s current version with the tag before diagnosing build failures.

## Three application ids, none interchangeable

| id | what it is |
|---|---|
| `com.ventouxlabs.paperlessgo.nogoogle` | **the F-Droid build** — no ML Kit, Dart deskew fallback, no OCR suggestions |
| `com.ventouxlabs.paperlessgo` | the GitHub Releases / Play build |
| `com.ventoux.paperlessgo` | burned on Play, never reusable; survives only as the Kotlin `namespace` |

Checking F-Droid for either of the last two returns `NOT_FOUND`, which reads as
"not published" and is wrong.

## F-Droid builds from the GitLab mirror, not GitHub

    Repo: https://gitlab.com/selector4560/paperless-go.git

`UpdateCheckMode: Tags` scans **that** remote. A release tagged only on GitHub is
invisible to F-Droid — this has now stranded users twice (handoff 16, and again
at v1.1.8-v1.2.1). **Confirm the automatic mirror job succeeded after every release.**

## Recovery for [#77](https://github.com/ventouxlabs/paperless-go/issues/77)

On 21 December 2026 the catalog still served 1.1.7. The mirror had v1.5.2
but lacked v1.6.0 after the push failed authentication. The earlier catalog
lag predates this failure. Check both stages independently.

1. Restore write access for the release job through the GitHub Actions
   secret `GITLAB_MIRROR_TOKEN`. Compare the remote tag objects with
   `git ls-remote --tags` on each repository. Preserve existing tags.
2. Use a new release containing [#81](https://github.com/ventouxlabs/paperless-go/pull/81).
   The v1.6.0 tag predates the stripped lockfile repair. Restoring the mirror
   alone leaves that tag unable to pass the enforced dependency check.
3. Check the [upstream recipe](https://gitlab.com/fdroid/fdroiddata/-/blob/master/metadata/com.ventouxlabs.paperlessgo.nogoogle.yml)
   for the new commit and three ABI codes. If unchanged, investigate tag
   detection. If updated, check build logs for each ABI and confirm the
   [public catalog](https://f-droid.org/api/v1/packages/com.ventouxlabs.paperlessgo.nogoogle)
   actually serves the new codes before closing #77.

## What in this directory IS live

- `fr-FR/` contains the French title and listing descriptions.
- `en-US/` — fastlane-style listing text and per-version changelogs, read by
  F-Droid from the app repo. Changelog files are named by the per-ABI version
  code: `versionCode * 10 + abi`, where armeabi-v7a=1, arm64-v8a=2, x86_64=3.
  So versionCode 16 means `161.txt`, `162.txt`, `163.txt`.

## Do not delete `pubspec.lock.fdroid`

The upstream recipe does `cp pubspec.lock.fdroid pubspec.lock` before
`flutter pub get --enforce-lockfile`. It is a lockfile pre-resolved against the
stripped `pubspec.yaml` (no `google_mlkit_text_recognition`,
no `cunning_document_scanner`, and their orphaned transitive deps). CI checks the
stripped manifest against this lockfile on every pull request.
