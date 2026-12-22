# 31 — Session Handoff (2026-12-22) — feature requests #97, #98 and #101 merged

Supersedes `30-handoff.md`. v1.7.0 is still the latest release; everything below
is on `main` and under Unreleased in the changelog.

## Merged since handoff 30

Each was reviewed and merged on green CI.

| PR | Change |
|---|---|
| #106, #107 | Dependabot updates |
| #108, #109 | "Apply template" on upload loads saved templates; compressing stops with a message when a page cannot be read |
| #110 | Share link expiry and file version (#101) |
| #111 | Find in the content of a document (#97) |
| #112 | Search in the PDF preview (#98), GitHub and Play builds only |
| #113 | A document lists only its own share links; a view-only user sees their own, with a note |

## Next (needs the owner)

1. **F-Droid, fdroiddata !63489 is still open**, so F-Droid still builds from
   GitLab. Paste the corrected recipe, `debug/reports/com.ventouxlabs.paperlessgo.nogoogle-v1.7.0.yml`
   (local only), and read the reviewer's comment, which needs a sign-in. Keep the
   GitLab mirror until the catalog serves 1.7.0; then close #77 and remove the
   mirroring. GitLab still rejects `GITLAB_MIRROR_TOKEN`.
2. **Before F-Droid builds the release after 1.7.0,** its recipe needs two changes
   from #112, described in `docs/prp/release-workflow.md`: drop `pdfrx` from
   `pubspec.yaml`, and copy `pdf_viewer_stub.dart` over `pdf_viewer.dart`.
3. **Phone checks.** Nothing below has run on a physical phone:
   - PDF search, including a long scanned document
   - password-protected PDFs in at least two viewers (only qpdf has opened one)
   - the biometric grace period (#76) and browser sign-in (#51)
4. **A live-server check of share links,** as an editor and as a view-only user.
   The server's behaviour was read from its source, not observed.
5. **Google Play (#13, #4).** Reviewer access, then signing with the existing
   release key.

## Known limits of the PDF search

- One page that cannot be loaded makes the whole preview show an error.
- Words hyphenated at a line end are not found, nor are phrases that span two
  lines on pages rotated by 90 degrees.
- A full-text query of several words is searched as one phrase.
- Arabic and Hebrew are untested, and the F-Droid stub was built but not run.
- The universal APK grows by about 17 MB, an arm64 download by about 3 MB.

F-Droid could get this search later by building PDFium from source.

## Open problems, not fixed

- **Flaky test:** `test/widget/documents/protect_pdf_share_test.dart` can fail on a
  busy machine with "A Timer is still pending". The timer is the thumbnail
  cache's cleanup (`CacheStore._scheduleCleanup`). `main` without #113 failed the
  same way.
- **Old servers:** the app asks for API version 9. Paperless-ngx v2.14.0 allows
  only 1 to 6 and, from its source, should answer 406, though the README promises
  v2.x+. Find the first release that accepts 9, then correct the README or the app.
- **Share links section:** no retry after a failed load, and two overlapping loads
  can finish in the wrong order.
- A template's storage path is not applied on upload.
- Compressed and protected PDFs have pages 1.5 times the original size (from
  reading the code).
- About 10 committed `.g.dart` files are out of date.
- Carried over from handoff 30 and not rechecked: page files named by millisecond
  can collide, and share, compress and protect leave files in the temp directory.
