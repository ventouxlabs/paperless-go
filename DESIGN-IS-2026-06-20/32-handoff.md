# 32 — Session Handoff (2026-12-23) — the open problems from 31 are mostly fixed

Supersedes `31-handoff.md`. v1.7.0 is still the latest release; everything below
is on `main`, and what users can see is under Unreleased in the changelog.

## Merged since handoff 31

Checked with `gh`: all are merged. `main` is at `4be0d99`.

| PR | Change |
|---|---|
| #115 | A server older than Paperless-ngx 2.16 is named as the problem; README and store text state 2.16 |
| #116 | Fixes the flaky detail screen tests, with a fake thumbnail cache |
| #117 | Compressed and protected PDFs keep their page size; temporary export copies are deleted |
| #118 | Processed scan pages get unique file names |
| #119 | Stale share link loads are ignored; a failed load can be retried |
| #120 | Regenerated stale generated files |
| #121 | Applying a template on upload sets its storage path |
| #122 | The PDF preview shows the pages it can load, and searches separate words from a full-text query |
| #123 | Tests for offline tags, scan preset, PDF quality, rotation direction and a typed password |
| #124 | Login, share and scan tests on the opt-in Android emulator |

No other pull request was open when this was written, apart from the one that
adds this file.

## Next (needs the owner)

1. **F-Droid, fdroiddata !63489 is still open** (GitLab API, 2026-12-23: opened,
   label `waiting-for-upstream`, last updated 2026-12-22), so F-Droid still builds
   from GitLab. Paste the corrected recipe,
   `debug/reports/com.ventouxlabs.paperlessgo.nogoogle-v1.7.0.yml` (local only),
   and read the reviewer's comment, which needs a sign-in. Keep the GitLab mirror
   until the catalog serves 1.7.0; then close #77 and remove the mirroring. At
   handoff 31 GitLab still rejected `GITLAB_MIRROR_TOKEN` (not rechecked).
2. **Before F-Droid builds the release after 1.7.0,** its recipe needs two changes
   from #112, described in `docs/prp/release-workflow.md`: drop `pdfrx` from
   `pubspec.yaml`, and copy `pdf_viewer_stub.dart` over `pdf_viewer.dart`.
3. **Phone checks.** Nothing below has run on a physical phone:
   - PDF search, including a long scanned document and a damaged PDF
   - password-protected PDFs in at least two viewers (only qpdf has opened one)
   - the biometric grace period (#76) and browser sign-in (#51)
   - this round: compressing a PDF with rotated pages, sharing and saving
     (does the receiver still get the file after the app deletes its copy?),
     applying a template with a storage path, and the share link Retry button
4. **A live-server check** of share links, as an editor and as a view-only user,
   and of the message against a server older than 2.16. Both were worked out from
   source, not observed.
5. **Run the device tests on `main`** (dispatch `ci.yml` with `device_tests`). The
   last run of #124 was on its branch, before #115, #116 and #118 reached it.
6. **Decide whether CI should check generated files.** See below.
7. **Google Play (#13, #4).** Reviewer access, then signing with the existing
   release key.

## Open problems, not fixed

Items marked "read" were found in the code and not reproduced.

- **Two generated files on `main` are stale again:**
  `lib/core/auth/server_profiles.g.dart` and
  `lib/features/documents/document_detail_notifier.g.dart` (a debug-only hash and
  doc comments; confirmed by running `build_runner` on `4be0d99`). No CI step runs
  it. A check should start without a cached `.dart_tool/build`: with a warm cache
  an incremental run has missed a stale file.
- **Annotated PDFs have pages twice the original size** (read): `annotate_screen`
  renders at scale 2.0 and `buildAnnotatedPdf` uses the pixels as points. Same
  cause as the bug #117 fixed for compress and protect.
- **Temporary files still left behind** (read): `annotate_<id>`, `annotated.pdf`
  and `preview_<id>`; `compressed_`/`protected_` files if the app is killed before
  sharing; files left by earlier versions in the cache root; and the copy
  `share_plus` keeps in `cache/share_plus` until the next share.
- **`PdfRendererPlugin.kt`** (read) renders on the method-call thread, and does not
  close the renderer or file if rendering throws.
- **Switching to a saved profile** that fails for a reason other than an old
  server, such as an expired token, shows no message (read).
- **"Server too old" can be wrong** (read): any 406 with a `detail` string is
  reported that way. `main` of Paperless-ngx allows only API 9 and 10, so if a
  release drops 9 the app will tell users of a newer server to upgrade. The
  connection test also still passes an old server that answers through a redirect.
- Some sign-in errors in `auth_service.dart` are English only.
- **Templates** (read): if a template's storage path, correspondent or type was
  deleted on the server, the upload still sends the old id. Templates are not tied
  to a server profile.
- **Scan review:** with a preset other than None, the PDF preview quality slider
  has no effect (noted in #123).

## Known limits of the PDF search

- Words hyphenated at a line end are not found, nor are phrases that span two
  lines on pages rotated by 90 degrees.
- The preview does not ignore accents or use stemming as the server can.
- Unquoted two-word dates in a query, such as `created:previous month`, are only
  half removed (read).
- Editing the prefilled text of a multi-word query searches it as one phrase.
- `pdf_viewer.dart` imports internal files of `pdfrx_engine`, pinned only by
  `pubspec.lock`. Check them on any upgrade.
- Arabic and Hebrew are untested, and the F-Droid stub has not been run.
- The universal APK grew by about 17 MB, an arm64 download by about 3 MB.

F-Droid could get this search later by building PDFium from source.

## Test gaps

- The detail screen's "Save to folder" cleanup has no test.
- Widget tests that show a `DocumentCard` thumbnail outside the detail screen
  still use the real cache. `document_card_locked_test` failed when real time was
  forced to pass; call `useFakeThumbnailCache()` if one flakes.
- The emulator scan test checks that the PDF holds an image, not which one. Its
  local server answers unknown GET requests with an empty page. A cold-start share
  and the Android share menu are not covered; see `docs/device-flow-tests.md`.

## Not verified

- Nothing merged in this round ran on a physical phone or against a live
  Paperless-ngx server.
- CI on `4be0d99` (the merge of #121) was still running when this was written.
  The CI runs on `main` for the other merges, #115 to #124, passed.
- No release or F-Droid APK was built from the current `main`.
