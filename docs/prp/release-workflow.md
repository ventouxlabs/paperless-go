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
| #77 | v1.7.0 contains the lockfile fix and builds in the pipeline of fdroiddata merge request 63489. Finish that merge request, then verify the [F-Droid catalog](../../metadata/README.md). |
| #13, #4 | Follow the [Play checklist](../../play-store/SUBMISSION_CHECKLIST.md). The demo is intentionally offline. Provide ongoing access before submission. |

## Pull request history

CI repair #71 and release #79 preceded the follow-up work. #82 integrated
the external contributions from #49 and #52. #83 consolidated #61, #64
and #72. #38 was closed because the proposed Renovate setup duplicated
existing dependency updates. Check the release-only action on the next tag.
