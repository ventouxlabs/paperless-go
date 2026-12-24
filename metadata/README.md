# F-Droid metadata

**The build recipe is not in this repo.** It lives upstream in `fdroiddata`:

    metadata/com.ventouxlabs.paperlessgo.nogoogle.yml
    https://gitlab.com/fdroid/fdroiddata

A stale copy of that recipe used to sit here as `com.ventoux.paperlessgo.yml`,
pinned at 1.1.2 and filed under an id that was never published. It was mistaken
for the real thing and edited; deleted so there is one source of truth.

## v1.8.0

The Android version is `1.8.0+26`, with codes 261, 262 and 263. The merge request below still adds 1.7.1. Leave it at that version unless the F-Droid reviewers ask for a newer one, and add 1.8.0 after it merges. No recipe change is expected, because the dependencies and build files are the same as in 1.7.1, but it has not been built yet.

## v1.7.1 verification

The Android version of 1.7.1 is `1.7.1+25`. [fdroiddata !63489](https://gitlab.com/fdroid/fdroiddata/-/merge_requests/63489) moves the recipe's source from the GitLab mirror to GitHub. Until it merges, the release workflow still pushes the tag to the [GitLab mirror](https://gitlab.com/selector4560/paperless-go/-/tags) after the APK signature check.

Codes 251, 252 and 253 replace the 1.7.0 entries in that merge request, and `CurrentVersion` becomes 1.7.1. The entries need the [two recipe changes for the PDF viewer](../docs/prp/release-workflow.md#f-droid-recipe-change-for-the-pdf-viewer). On 23 December 2026 `fdroid build` built all three from that recipe in F-Droid's build server image. Once it is merged, check [F-Droid](https://f-droid.org/packages/com.ventouxlabs.paperlessgo.nogoogle/) for those codes before closing [#77](https://github.com/ventouxlabs/paperless-go/issues/77).

On 23 December 2026 the catalog still served 1.1.7, which has the redaction bug fixed in 1.7.1.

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
lag predates this failure.

The [update bot's merge request](https://gitlab.com/fdroid/fdroiddata/-/merge_requests/46562)
found v1.5.2 (codes 221–223). Its [build for code 221](https://gitlab.com/fdroid/fdroiddata/-/jobs/17870130429)
failed during prebuild. Flutter 3.41.3 needed different versions of
`matcher`, `meta`, `test_api` and `vector_math`. The proposed recipe strips
Google-related packages from `pubspec.lock` directly. The published recipe
copies `pubspec.lock.fdroid`. Both routes need to resolve without updates.
The [mirror issue](https://gitlab.com/selector4560/paperless-go/-/issues/1)
tracks the upstream report.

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

## Test a release candidate

Run these commands on Linux with the Flutter version in `.flutter-version`.
The script checks a clean archive of the specified commit or tag (default
`HEAD`). Commit any dependency changes first. Local build products and
signing files stay out of the archive.

```sh
scripts/check-fdroid.sh
scripts/check-fdroid.sh --build HEAD
```

The fast check runs in CI on pushes to main and pull requests. It checks
Flutter pin extraction, the package ID substitution, the stubs, both
lockfile strategies and that neither pdfrx nor PDFium is left. Revisit the pending recipe check when !46562
changes or closes. If resolution fails, regenerate the normal lockfile with
the pinned SDK and regenerate the F-Droid lockfile from the stripped manifest.
Review the resulting dependency changes before committing.

The full check also needs an Android SDK with build-tools and Java 17.
Alternatively, run **CI → Run workflow** with **Build and verify all three
F-Droid APKs** selected. This builds each ABI separately and checks the
package, version, code and native architecture, and that no pdfrx or PDFium
was packaged. Flutter regenerates the
release plugin list during each build. Leave dependency resolution enabled.
The temporary APKs are discarded. An upstream build and catalog check are
still needed.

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
no `cunning_document_scanner`, no `pdfrx`, and their orphaned transitive deps). CI checks the
stripped manifest against this lockfile on every pull request.
