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

## December 2026 queue

- Restore CI with #71. Ship native chat (#70, #73), AI suggestions (#44), full OCR text (#75) and navigation inset handling (#74). Verify three-button navigation on a device before closing #74.
- Track F-Droid availability (#77) and Play submission (#13) under distribution (#4).
- Review SSO (#52, #51) separately with sign-in, cancellation, logout and account-switch coverage. Resolve localization conflicts (#49, #45) and check both languages on login and lock screens.
- Recheck workflow updates #61, #64 and #72 against green main. Decide whether to add Renovate (#38) alongside Dependabot.
- Scope biometric grace period (#76) and public sharing URL (#78) separately.
