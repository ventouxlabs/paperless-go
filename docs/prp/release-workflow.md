# Paperless Go release workflow

## Restore CI first

1. Run `gh run list --branch main --workflow ci.yml --limit 3`. Match the latest push to the current main commit. Dependabot and mirror runs are separate.
2. If red, isolate the first failing change. Review the smallest repair and its tests. On Flutter 3.41.3 run `flutter pub get`, `flutter analyze` and `flutter test`, or use the equivalent CI run.
3. Before approving a fork run, confirm the source repository, commit, complete file list and diff. Review workflow permissions, dependencies, generated files and any changes to login, storage, logging or locked documents. Keep signing credentials out of PR builds. Record any additional device checks needed.
4. Require a successful analyze-and-test job for the reviewed revision. Recheck changes after any new push. Merge with `gh pr merge NUMBER --squash --match-head-commit SHA`. Wait for the resulting main push to pass CI before proceeding.

## Prepare and publish

1. Compare main to the last published tag. Separate fixes and ready features from outstanding proposals. Recheck issues against main before implementing them.
2. Update pubspec.yaml, CHANGELOG.md and all three per-ABI changelogs per [metadata instructions](../../metadata/README.md). Keep release tooling upgrades separate.
3. Run the candidate through PR CI, then verify the merged main SHA and its push CI. Check the [native chat verification notes](native-ai-chat-live-verification.md) for opt-in coverage. Record skipped live and device checks.
4. Tag only the verified commit. Pushing a v-prefixed tag triggers [Release](../../.github/workflows/release.yml), which checks the APK signing certificate before publishing. Monitor both jobs. Confirm the APK and AAB are attached and the tag reached GitLab.
5. If publication or mirroring fails, inspect the failed step and already published assets before retrying. Keep the tag fixed. Check F-Droid indexing separately from mirroring.

## F-Droid recipe change for the PDF viewer

From the first release after v1.7.0, the preview uses pdfrx, which brings a
prebuilt PDFium library that F-Droid does not accept. The recipe in fdroiddata
must remove it in the `prebuild` of every new build entry (one per ABI).
Leave the entries for v1.7.0 and older as they are: they have no such files.

Replace the line that strips `pubspec.yaml` with:

```yaml
      - sed -i -e '/google_mlkit/d' -e '/cunning_document_scanner/d' -e '/pdfrx/d'
        pubspec.yaml
```

Keep the line break: `fdroid rewritemeta` puts it there, and the merge request
fails its format check without it. Upload the finished file with GitLab's
**Replace** button. Pasting it lost the blank lines once, which failed the same
check.

Add this line after the three existing `cp lib/features/scanner/...` lines, and
before `flutter pub get`:

```yaml
      - cp lib/features/documents/pdf_viewer_stub.dart lib/features/documents/pdf_viewer.dart
```

`cp pubspec.lock.fdroid pubspec.lock` stays. Without the first change, the
enforced lockfile stops the build. Without the second, it stops compiling.
`scripts/check-fdroid.sh` runs the same steps, and fails if pdfrx or PDFium is
left. F-Droid adds new entries by copying the last one, so check them again
after the first release with this change.

When pdfrx changes, update the checksums in [pdfium.sh](../../scripts/pdfium.sh)
from the release that the build hook of pdfium_dart names.

## Follow-up after v1.6.0

The 21 December 2026 review covered eleven issues. Recheck the
[open list](https://github.com/ventouxlabs/paperless-go/issues) before
planning the next release.

| Issues | Evidence and remaining work |
|---|---|
| #70, #73, #44 | The signed v1.6.0 release includes native chat and hides the Chat tab when no backend is available. |
| #78, #76 | Released in v1.7.0. The reporter confirmed share URLs on a Pixel 7 (#101). Biometric grace periods still need a check on a release build. |
| #74 | [Android 14 navigation tests](https://github.com/ventouxlabs/paperless-go/actions/runs/50726802581) passed with three buttons and gestures, with and without Chat. |
| #51 | Released in v1.7.0. The [Android browser test](https://github.com/ventouxlabs/paperless-go/actions/runs/50729435087) used synthetic endpoints. Follow [the live test instructions](../sso.md) for a specific provider. |
| #45 | English and French shipped in v1.7.0. Follow the [translation guide](../localization.md) for changes and release checks. |
| #77 | The recipe for v1.7.1 is ready for fdroiddata merge request 63489 and builds in F-Droid's own image (see handoff 34). Finish that merge request, then verify the [F-Droid catalog](../../metadata/README.md). |
| #13, #4 | Follow the [Play checklist](../../play-store/SUBMISSION_CHECKLIST.md). The demo is intentionally offline. Provide ongoing access before submission. |

## Pull request history

CI repair #71 and release #79 preceded the follow-up work. #82 integrated
the external contributions from #49 and #52. #83 consolidated #61, #64
and #72. #38 was closed because the proposed Renovate setup duplicated
existing dependency updates. Check the release-only action on the next tag.
