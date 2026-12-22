# 30 — Session Handoff (2026-12-22) — v1.7.0 released, roadmap code items merged

Supersedes `29-handoff.md`, which was written before v1.7.0 was tagged.

## State

- **v1.7.0 is released** on GitHub from `e93d993`, with APK and AAB attached.
  The mirror push failed again: GitLab rejects `GITLAB_MIRROR_TOKEN`.
- Merged since then, each reviewed adversarially and merged on green CI:

| PR | Change |
|---|---|
| #100 | `PaperlessApi` split into one part file per resource |
| #99 | Opt-in emulator job (`device_tests` input of `ci.yml`), navigation test in both modes |
| #102 | AES-256 (revision 6) PDF encryption, checked with qpdf in CI |
| #103 | Widget tests for screens that had none, two more style guard rules |
| #104 | "Password Protect & Share" in the document actions, English and French |

- Main CI passed after each merge. #104 is the only change users will see and is
  under Unreleased in the changelog.
- Every code item in `.agent_native/agent_roadmap.md` is done, except device tests
  for login, scan and share. The export and SSO device tests exist but are manual.

## Next (needs the owner)

1. **F-Droid, fdroiddata !63489.** The pipeline for `a847e57` built 241, 242 and
   243. Only `fdroid rewritemeta` failed: the recipe lost its blank lines and its
   final newline. The correctly formatted file is
   `debug/reports/com.ventouxlabs.paperlessgo.nogoogle-v1.7.0.yml` (local only).
   Once it is merged and the catalog serves the new codes, close #77 and remove
   the GitLab mirroring.
2. **Phone check before releasing #104.** Protect a real PDF, share it, and open
   it in at least two Android viewers. Only qpdf has opened the output so far.
   Try a long PDF too: pages are rendered as images, so memory use is a risk.
3. **Play (#13, #4).** Reviewer access first, then the signing key choice.
4. **v1.7.0 on a phone:** the biometric grace period (#76) and browser sign-in
   against a real provider (#51).

## New requests, not started

#97 find in OCR text, #98 search in the PDF preview (probably needs a different
PDF viewer), #101 share link expiry and file version.

## Bugs found on the way, not fixed

- **"Apply template" on the upload screen says "No templates saved yet" when
  templates exist.** Seen in a test. `_showTemplatePicker` reads an auto-disposed
  provider that nothing on the screen watches.
- From reading the code, not reproduced:
  - Compress & Share silently drops a page whose image cannot be decoded.
  - A template's storage path is never applied on upload.
  - Enhanced or cropped pages are named by millisecond, so two finished in the
    same one would overwrite each other.
  - Share, compress and protect leave the downloaded original in the app's temp
    directory. Compress also leaves its output there.
- Test gaps the reviewers noted: tags on offline queueing, the scan preset step,
  PDF quality and rotation direction, and that the typed password is the one
  passed to `protectPdf`.

## This machine

- `~/flutter-sdks` is gone. Checks ran in the `paperless-flutter-ci:3.41.3` podman
  image with the SDK from `/data/user/.vibe-code-tower-migration/sdk/flutter`.
  `paperless-flutter-ci-qpdf:3.41.3` adds qpdf and poppler; without qpdf the
  encryption tests that need it skip locally.
