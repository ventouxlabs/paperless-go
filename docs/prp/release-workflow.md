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

## Issue priorities for v1.6.0 follow-up

Snapshot of the 11 open issues on 21 December 2026. Verify release coverage first, then prioritize access to updates and privacy. The order below is a recommendation.

| Order | Issue | Next decision or completion check |
|---|---|---|
| Verify release | [#70](https://github.com/ventouxlabs/paperless-go/issues/70) Native chat | Confirm the signed APK is publicly downloadable with [#50](https://github.com/ventouxlabs/paperless-go/pull/50) included. |
| Verify release | [#73](https://github.com/ventouxlabs/paperless-go/issues/73) Chat tab | Confirm v1.6.0 hides Chat without a backend. The provider test covers the unavailable state. |
| Verify release | [#44](https://github.com/ventouxlabs/paperless-go/issues/44) Native AI | Confirm archive chat, document chat and editable suggestions in document details. Split optional upload and Inbox integration into follow-up work. |
| 1 | [#77](https://github.com/ventouxlabs/paperless-go/issues/77) F-Droid | The public listing still serves 1.1.7. Check upstream update detection, then build logs for all three ABIs. A mirrored tag alone does not update users. |
| 2 | [#78](https://github.com/ventouxlabs/paperless-go/issues/78) Public share URL | A reporter says private URL prefixes appear in shared links. Support a separate public base for links while retaining the login URL for API calls. Test both base paths and profiles. |
| 3 | [#74](https://github.com/ventouxlabs/paperless-go/issues/74) Android navigation | Test three-button navigation on a physical device with and without the keyboard. The inset test alone cannot confirm the reported overlap is gone. |
| 4 | [#51](https://github.com/ventouxlabs/paperless-go/issues/51) Browser SSO | Review [#52](https://github.com/ventouxlabs/paperless-go/pull/52) independently before running it. Verify account selection, cancellation and sign-out with a test provider. Keep password and token login working. |
| 5 | [#13](https://github.com/ventouxlabs/paperless-go/issues/13) Play submission | Start organization verification in parallel. Follow the [submission checklist](../../play-store/SUBMISSION_CHECKLIST.md) through signing and review. |
| 6 | [#45](https://github.com/ventouxlabs/paperless-go/issues/45) Localization | Resolve [#49](https://github.com/ventouxlabs/paperless-go/pull/49) conflicts after login changes settle. Verify French and English login, lock and settings screens before expanding coverage. |
| 7 | [#76](https://github.com/ventouxlabs/paperless-go/issues/76) Biometric grace period | Keep immediate locking as the default. Cover cold start and separate document locks for every interval. |
| Track | [#4](https://github.com/ventouxlabs/paperless-go/issues/4) Distribution | Parent of [#13](https://github.com/ventouxlabs/paperless-go/issues/13). Track Play progress here without duplicating implementation. |

## Pull requests

The CI repair [#71](https://github.com/ventouxlabs/paperless-go/pull/71) and release [#79](https://github.com/ventouxlabs/paperless-go/pull/79) merged. Review [#52](https://github.com/ventouxlabs/paperless-go/pull/52) and [#49](https://github.com/ventouxlabs/paperless-go/pull/49) separately as described above. Recheck pinned Actions updates [#61](https://github.com/ventouxlabs/paperless-go/pull/61), [#64](https://github.com/ventouxlabs/paperless-go/pull/64) and [#72](https://github.com/ventouxlabs/paperless-go/pull/72) against green main before touching the next release pipeline. Decide whether Renovate [#38](https://github.com/ventouxlabs/paperless-go/pull/38) duplicates Dependabot.
