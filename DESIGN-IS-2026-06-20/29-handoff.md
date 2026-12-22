# 29 — Session Handoff (2026-12-22) — v1.7.0 prepared locally, F-Droid still blocked on the mirror

Supersedes the "Next" section of `28-handoff.md`. The 21 December records are in
`debug/reports/` (local only): `overnight-2026-12-21.md`, `fdroid-77-handoff.md`
and `external-pr-review-2026-12-21.md`.

## State

- Latest release is **v1.6.0**. `main` is `cc8dcf9`, CI green, no open PRs.
- Branch `release/v1.7.0` (local, not pushed) has `pubspec.yaml` at `1.7.0+24`,
  the CHANGELOG entry and changelogs `241`–`243`. **Those are uncommitted.**
  Only this handoff is committed there.
- Checked on that tree with Flutter 3.41.3: `flutter analyze` clean, 880 tests
  passed, 3 skipped. No device or Android build check this session.
- F-Droid still serves 1.1.7. The mirror
  (`gitlab.com/selector4560/paperless-go`) stops at tag v1.5.2; its `main` is
  `ae6de25`, an ancestor of ours.
- fdroiddata !46562 is still open at `113959f`, pipeline failed, labelled
  `waiting-for-upstream`. It only covers v1.5.2.

## Next (each needs the owner)

**Decided later on 22 December: F-Droid moves to GitHub.** Submitted as
fdroiddata !63489 (source address only). Its `checkupdates` job failed because
the recipe does not list v1.6.0, which cannot be built. After v1.7.0 is tagged,
add codes 241-243 and `CurrentVersion` to that merge request. Keep mirroring
until it is merged. Item 1 below is only needed if the merge request stalls.

1. Set a new `GITLAB_MIRROR_TOKEN` Actions secret (write access to the mirror).
   The release job's push failed authentication on v1.6.0.
2. Commit the release files, push, open the PR, merge on green.
3. Before tagging, decide on a device check: #78 and #76 want a retest on a
   release build, and browser sign-in has only run against test doubles.
4. Tag `v1.7.0` on the verified `main` commit. Confirm both release jobs, the
   mirror tag, then F-Droid codes 241–243 before closing #77.
5. #13 / #4: Play Console submission. Reviewer access must be provisioned first,
   since the demo server is shut down.

The v1.5.2 recipe patch for !46562 (`debug/reports/`) was never submitted. A
v1.7.0 that the bot picks up makes it unnecessary.

## This machine

- `~/flutter-sdks` is gone. Run checks in the `paperless-flutter-ci:3.41.3`
  podman image (system packages only), mounting the SDK at
  `/data/user/.vibe-code-tower-migration/sdk/flutter` with `:O`, on a copy of
  the tree. That directory looks like a migration leftover, so it may vanish.
- No `gitlab` git remote in this clone, and SSH to gitlab.com fails host key
  verification. "Push to both" needs that fixed first.
- `.trail/README.md`, `.trail/hook.cjs` and `docs/prp/publicity-v1.6.0.md` were
  already uncommitted at session start and were left alone.
